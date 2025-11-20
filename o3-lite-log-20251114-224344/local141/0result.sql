WITH sales_by_year AS (
    -- yearly total sales (using SubTotal) for each salesperson
    SELECT
        "salespersonid"                     AS salesperson_id,
        strftime('%Y', "orderdate")         AS sales_year,
        SUM("subtotal")                     AS total_sales
    FROM "salesorderheader"
    WHERE "salespersonid" IS NOT NULL
    GROUP BY "salespersonid",
             strftime('%Y', "orderdate")
),
quota_by_year AS (
    -- yearly sales quota for each salesperson
    SELECT
        "BusinessEntityID"                  AS salesperson_id,
        strftime('%Y', "QuotaDate")         AS sales_year,
        SUM("SalesQuota")                   AS yearly_quota
    FROM "SalesPersonQuotaHistory"
    GROUP BY "BusinessEntityID",
             strftime('%Y', "QuotaDate")
),
-- combine both datasets, keeping rows that appear in either table
combined AS (
    -- rows where we have sales (with or without matching quota)
    SELECT
        s.salesperson_id,
        s.sales_year,
        s.total_sales,
        COALESCE(q.yearly_quota, 0) AS yearly_quota
    FROM sales_by_year s
    LEFT JOIN quota_by_year q
           ON  s.salesperson_id = q.salesperson_id
           AND s.sales_year      = q.sales_year

    UNION

    -- rows where we have quota but no sales
    SELECT
        q.salesperson_id,
        q.sales_year,
        0                          AS total_sales,
        q.yearly_quota
    FROM quota_by_year q
    LEFT JOIN sales_by_year s
           ON  s.salesperson_id = q.salesperson_id
           AND s.sales_year      = q.sales_year
    WHERE s.salesperson_id IS NULL
)
-- final result with difference between sales and quota
SELECT
    salesperson_id,
    sales_year                        AS year,
    ROUND(total_sales, 4)             AS total_sales,
    ROUND(yearly_quota, 4)            AS yearly_quota,
    ROUND(total_sales - yearly_quota, 4) AS difference
FROM combined
ORDER BY salesperson_id,
         year;