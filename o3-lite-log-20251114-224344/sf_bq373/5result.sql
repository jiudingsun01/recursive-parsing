WITH months AS (   -- list of the 12 months in 2014
    SELECT DATE_TRUNC('month',
                      DATEADD(month, SEQ4(), DATE '2014-01-01'))  AS month_start
    FROM TABLE(GENERATOR(ROWCOUNT => 12))
),

-- invoices and lines for 2014
invoice_lines_2014 AS (
    SELECT  inv."CustomerID",
            DATE_TRUNC('month', TO_DATE(inv."InvoiceDate")) AS month_start,
            SUM(il."ExtendedPrice")                        AS monthly_total
    FROM    WIDE_WORLD_IMPORTERS.WIDE_WORLD_IMPORTERS.SALES_INVOICES      inv
    JOIN    WIDE_WORLD_IMPORTERS.WIDE_WORLD_IMPORTERS.SALES_INVOICELINES  il
              ON inv."InvoiceID" = il."InvoiceID"
    WHERE   TO_DATE(inv."InvoiceDate") >= DATE '2014-01-01'
      AND   TO_DATE(inv."InvoiceDate") <  DATE '2015-01-01'
    GROUP BY inv."CustomerID",
             DATE_TRUNC('month', TO_DATE(inv."InvoiceDate"))
),

-- customers that had at least one invoice in 2014
customers_2014 AS (
    SELECT DISTINCT "CustomerID"
    FROM   invoice_lines_2014
),

-- ensure every customer has a row for every month (fill with zero where missing)
customer_month_totals AS (
    SELECT  c."CustomerID",
            m.month_start,
            COALESCE(il.monthly_total, 0) AS monthly_total
    FROM    customers_2014  c
    CROSS JOIN months        m
    LEFT  JOIN invoice_lines_2014 il
           ON il."CustomerID" = c."CustomerID"
          AND il.month_start  = m.month_start
),

-- average monthly spend per customer (across the 12 months, zeros included)
customer_avg_spend AS (
    SELECT  "CustomerID",
            AVG(monthly_total) AS avg_monthly_spend
    FROM    customer_month_totals
    GROUP BY "CustomerID"
)

-- median of those average monthly spends
SELECT  MEDIAN(avg_monthly_spend) AS median_average_monthly_spend
FROM    customer_avg_spend;