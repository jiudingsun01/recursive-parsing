WITH quota_year AS (
    /* Annual quota per salesperson */
    SELECT 
        "BusinessEntityID"              AS salesperson_id,
        strftime('%Y', "QuotaDate")     AS sales_year,
        SUM("SalesQuota")               AS annual_quota
    FROM "SalesPersonQuotaHistory"
    GROUP BY salesperson_id, sales_year
),
sales_year AS (
    /* Annual sales (subtotal) per salesperson */
    SELECT
        "salespersonid"                 AS salesperson_id,
        strftime('%Y', "orderdate")     AS sales_year,
        SUM("subtotal")                 AS annual_sales
    FROM "salesorderheader"
    WHERE "salespersonid" IS NOT NULL
    GROUP BY salesperson_id, sales_year
)

/* Combine quotas and sales, compute differences */
SELECT
    q.salesperson_id,
    q.sales_year,
    COALESCE(s.annual_sales, 0)                      AS total_sales,
    q.annual_quota,
    COALESCE(s.annual_sales, 0) - q.annual_quota    AS difference
FROM quota_year q
LEFT JOIN sales_year s
       ON q.salesperson_id = s.salesperson_id
      AND q.sales_year      = s.sales_year

UNION

/* Include years where a salesperson had sales but no quota */
SELECT
    s.salesperson_id,
    s.sales_year,
    s.annual_sales                                AS total_sales,
    0.0                                           AS annual_quota,
    s.annual_sales                                AS difference
FROM sales_year s
LEFT JOIN quota_year q
       ON q.salesperson_id = s.salesperson_id
      AND q.sales_year     = s.sales_year
WHERE q.salesperson_id IS NULL

ORDER BY 1, 2;