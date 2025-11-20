WITH
/* 1.  Yearly total sales (TotalDue) for each salesperson */
sales AS (
    SELECT 
        salespersonid            AS salespersonid,
        strftime('%Y', orderdate) AS sales_year,
        SUM(totaldue)            AS total_sales
    FROM salesorderheader
    WHERE salespersonid IS NOT NULL
    GROUP BY salespersonid, sales_year
),

/* 2.  Yearly summed sales quota for each salesperson */
quota AS (
    SELECT
        BusinessEntityID         AS salespersonid,
        strftime('%Y', QuotaDate) AS sales_year,
        SUM(SalesQuota)          AS total_quota
    FROM SalesPersonQuotaHistory
    GROUP BY BusinessEntityID, sales_year
),

/* 3.  Combine both sets, emulating a FULL OUTER JOIN */
combined AS (
    /* sales rows with (possible) matching quota */
    SELECT 
        s.salespersonid,
        s.sales_year,
        s.total_sales,
        COALESCE(q.total_quota, 0) AS total_quota
    FROM sales s
    LEFT JOIN quota q
      ON s.salespersonid = q.salespersonid
     AND s.sales_year    = q.sales_year

    UNION

    /* quota rows with no matching sales */
    SELECT
        q.salespersonid,
        q.sales_year,
        COALESCE(s.total_sales, 0) AS total_sales,
        q.total_quota
    FROM quota q
    LEFT JOIN sales s
      ON q.salespersonid = s.salespersonid
     AND q.sales_year    = s.sales_year
)

/* 4.  Final result with difference */
SELECT
    salespersonid,
    sales_year        AS year,
    total_sales,
    total_quota,
    ROUND(total_sales - total_quota, 4) AS difference
FROM combined
ORDER BY salespersonid, year;