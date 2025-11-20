WITH sales_per_year AS (                -- yearly total sales for each salesperson
    SELECT
        soh.salespersonid            AS salespersonid,
        CAST(strftime('%Y', soh.orderdate) AS INTEGER) AS year,
        SUM(soh.subtotal)            AS total_sales
    FROM salesorderheader AS soh
    WHERE soh.salespersonid IS NOT NULL
    GROUP BY soh.salespersonid,
             CAST(strftime('%Y', soh.orderdate) AS INTEGER)
),
quota_per_year AS (                    -- yearly quota (sum of all quota rows in the year)
    SELECT
        sph.BusinessEntityID         AS salespersonid,
        CAST(strftime('%Y', sph.QuotaDate) AS INTEGER) AS year,
        SUM(sph.SalesQuota)          AS annual_quota
    FROM SalesPersonQuotaHistory AS sph
    GROUP BY sph.BusinessEntityID,
             CAST(strftime('%Y', sph.QuotaDate) AS INTEGER)
),
-- combine the 2 sets; SQLite lacks FULL OUTER JOIN, so use UNION of 2 LEFT JOINs
combined AS (
    -- part with sales present (left-join quotas)
    SELECT
        s.salespersonid,
        s.year,
        s.total_sales,
        COALESCE(q.annual_quota, 0)      AS annual_quota
    FROM   sales_per_year AS s
    LEFT JOIN quota_per_year AS q
           ON  q.salespersonid = s.salespersonid
           AND q.year          = s.year

    UNION

    -- part with quotas that have no matching sales
    SELECT
        q.salespersonid,
        q.year,
        COALESCE(s.total_sales, 0)       AS total_sales,
        q.annual_quota
    FROM   quota_per_year  AS q
    LEFT JOIN sales_per_year AS s
           ON  s.salespersonid = q.salespersonid
           AND s.year          = q.year
    WHERE  s.salespersonid IS NULL
)
SELECT
    salespersonid,
    year,
    ROUND(total_sales, 4)      AS total_sales,
    ROUND(annual_quota, 4)     AS annual_quota,
    ROUND(total_sales - annual_quota, 4) AS difference   -- positive means exceeded quota
FROM   combined
ORDER BY salespersonid, year;