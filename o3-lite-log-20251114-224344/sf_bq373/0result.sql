WITH customer_totals_2014 AS (   -- total invoice-line value per customer for calendar year 2014
    SELECT  inv."CustomerID"                                                   AS customer_id ,
            SUM(il."ExtendedPrice")                                            AS total_2014
    FROM    WIDE_WORLD_IMPORTERS.WIDE_WORLD_IMPORTERS.SALES_INVOICELINES  il
    JOIN    WIDE_WORLD_IMPORTERS.WIDE_WORLD_IMPORTERS.SALES_INVOICES       inv
           ON  il."InvoiceID" = inv."InvoiceID"
    WHERE   TO_DATE(inv."InvoiceDate", 'YYYY-MM-DD') >= '2014-01-01'
      AND   TO_DATE(inv."InvoiceDate", 'YYYY-MM-DD') <  '2015-01-01'
    GROUP BY inv."CustomerID"
),
customer_avg_monthly AS (        -- average monthly spend for each customer (treating missing months as 0)
    SELECT  customer_id,
            total_2014 / 12                                       AS avg_monthly_spend
    FROM    customer_totals_2014
)
SELECT  TO_DECIMAL(                       -- median of the average monthly spends, to four decimals
            PERCENTILE_CONT(0.5) 
            WITHIN GROUP (ORDER BY avg_monthly_spend),
            38, 4
        )  AS median_avg_monthly_spend
FROM    customer_avg_monthly;