WITH
-- 1. Yearly total sales for each salesperson
sales_per_year AS (
    SELECT
        salespersonid            AS businessentityid,
        CAST(strftime('%Y', orderdate) AS INTEGER) AS year,
        SUM(totaldue)            AS total_sales
    FROM salesorderheader
    WHERE salespersonid IS NOT NULL
    GROUP BY salespersonid,
             CAST(strftime('%Y', orderdate) AS INTEGER)
),

-- 2. Yearly summed quota for each salesperson
quota_per_year AS (
    SELECT
        BusinessEntityID         AS businessentityid,
        CAST(strftime('%Y', QuotaDate) AS INTEGER) AS year,
        SUM(SalesQuota)          AS total_quota
    FROM SalesPersonQuotaHistory
    GROUP BY BusinessEntityID,
             CAST(strftime('%Y', QuotaDate) AS INTEGER)
),

-- 3. Combine every (salesperson, year) appearing in either table
all_years AS (
    SELECT businessentityid, year FROM sales_per_year
    UNION
    SELECT businessentityid, year FROM quota_per_year
)

-- 4. Bring everything together and compute the difference
SELECT
    a.businessentityid                    AS salesperson_id,
    a.year,
    COALESCE(s.total_sales, 0)            AS total_sales,
    COALESCE(q.total_quota, 0)            AS total_quota,
    COALESCE(s.total_sales, 0) 
      - COALESCE(q.total_quota, 0)        AS difference
FROM all_years           AS a
LEFT JOIN sales_per_year AS s
       ON s.businessentityid = a.businessentityid
      AND s.year           = a.year
LEFT JOIN quota_per_year AS q
       ON q.businessentityid = a.businessentityid
      AND q.year           = a.year
ORDER BY
    a.businessentityid,
    a.year;