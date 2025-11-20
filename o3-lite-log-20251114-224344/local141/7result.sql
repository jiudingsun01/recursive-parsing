WITH
-- yearly total sales per salesperson
sales AS (
    SELECT
        "salespersonid"               AS businessentityid,
        CAST(strftime('%Y', "orderdate") AS INTEGER) AS year,
        SUM("totaldue")               AS total_sales
    FROM "salesorderheader"
    WHERE "salespersonid" IS NOT NULL
    GROUP BY "salespersonid",
             CAST(strftime('%Y', "orderdate") AS INTEGER)
),
-- yearly quota per salesperson (sum of all quota rows in that year)
quota AS (
    SELECT
        "BusinessEntityID"            AS businessentityid,
        CAST(strftime('%Y', "QuotaDate") AS INTEGER) AS year,
        SUM("SalesQuota")             AS annual_quota
    FROM "SalesPersonQuotaHistory"
    GROUP BY "BusinessEntityID",
             CAST(strftime('%Y', "QuotaDate") AS INTEGER)
)

SELECT
    s.businessentityid,
    s.year,
    ROUND(s.total_sales, 4)          AS total_sales,
    ROUND(q.annual_quota, 4)         AS annual_quota,
    ROUND(s.total_sales - q.annual_quota, 4) AS difference
FROM   sales AS s
JOIN   quota AS q
       ON  s.businessentityid = q.businessentityid
       AND s.year            = q.year
ORDER BY
    s.businessentityid,
    s.year;