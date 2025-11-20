WITH 
/* yearly total sales per salesperson */
sales AS (
    SELECT 
        salespersonid,
        strftime('%Y', orderdate) AS year,
        SUM(subtotal)           AS total_sales
    FROM salesorderheader
    WHERE salespersonid IS NOT NULL
    GROUP BY salespersonid, year
),
/* yearly quota per salesperson */
quota AS (
    SELECT 
        BusinessEntityID        AS salespersonid,
        strftime('%Y', QuotaDate) AS year,
        SUM(SalesQuota)         AS annual_quota
    FROM SalesPersonQuotaHistory
    GROUP BY BusinessEntityID, year
),
/* all salesperson–year combinations that appear in either set */
all_periods AS (
    SELECT salespersonid, year FROM sales
    UNION
    SELECT salespersonid, year FROM quota
)
/* compute difference between sales and quota */
SELECT
    ap.salespersonid,
    ap.year,
    COALESCE(s.total_sales, 0)    AS total_sales,
    COALESCE(q.annual_quota, 0)   AS annual_quota,
    COALESCE(s.total_sales, 0) - 
    COALESCE(q.annual_quota, 0)   AS difference
FROM all_periods ap
LEFT JOIN sales s
       ON s.salespersonid = ap.salespersonid
      AND s.year          = ap.year
LEFT JOIN quota q
       ON q.salespersonid = ap.salespersonid
      AND q.year          = ap.year
ORDER BY ap.salespersonid, ap.year;