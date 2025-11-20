WITH
-- 1. Yearly total sales for every salesperson
annual_sales AS (
    SELECT
        salespersonid                              AS salesperson_id,
        strftime('%Y', orderdate)                  AS sales_year,
        SUM(totaldue)                              AS total_sales
    FROM   salesorderheader
    WHERE  salespersonid IS NOT NULL              -- ignore orders with no salesperson
    GROUP  BY salespersonid,
              sales_year
),

-- 2. Yearly quota (sum of all quota rows) for every salesperson
annual_quota AS (
    SELECT
        BusinessEntityID                           AS salesperson_id,
        strftime('%Y', QuotaDate)                  AS sales_year,
        SUM(SalesQuota)                            AS total_quota
    FROM   SalesPersonQuotaHistory
    GROUP  BY BusinessEntityID,
              sales_year
),

-- 3. Put both sets together so we can handle “missing on one side” cases
combined AS (
    SELECT salesperson_id, sales_year, total_sales, NULL        AS total_quota
    FROM   annual_sales
    UNION ALL
    SELECT salesperson_id, sales_year, NULL                     AS total_sales, total_quota
    FROM   annual_quota
)

-- 4. Aggregate to get both figures side by side and compute the difference
SELECT
    salesperson_id                      AS salesperson,
    sales_year                          AS year,
    SUM(CASE WHEN total_sales IS NOT NULL THEN total_sales ELSE 0 END) AS total_sales,
    SUM(CASE WHEN total_quota IS NOT NULL THEN total_quota ELSE 0 END) AS total_quota,
    SUM(CASE WHEN total_sales IS NOT NULL THEN total_sales ELSE 0 END)
      - SUM(CASE WHEN total_quota IS NOT NULL THEN total_quota ELSE 0 END) AS difference
FROM   combined
GROUP  BY salesperson_id, sales_year
ORDER  BY salesperson_id, sales_year;