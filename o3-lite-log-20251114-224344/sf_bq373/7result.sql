WITH invoices_2014 AS (
    SELECT 
        i."InvoiceID",
        i."CustomerID",
        TO_DATE(i."InvoiceDate")           AS invoice_date
    FROM WIDE_WORLD_IMPORTERS.WIDE_WORLD_IMPORTERS.SALES_INVOICES i
    WHERE YEAR(TO_DATE(i."InvoiceDate")) = 2014
), 
monthly_totals AS (
    /*  Sum invoice-line extended prices per customer per month  */
    SELECT
        inv."CustomerID",
        TO_CHAR(inv.invoice_date, 'YYYY-MM')              AS year_month,
        SUM(il."ExtendedPrice")                           AS month_amount
    FROM invoices_2014               inv
    JOIN WIDE_WORLD_IMPORTERS.WIDE_WORLD_IMPORTERS.SALES_INVOICELINES il
      ON il."InvoiceID" = inv."InvoiceID"
    GROUP BY 
        inv."CustomerID",
        year_month
), 
customer_avg AS (
    /*  Average monthly spend for each customer  
        (only months that had spending are considered)     */
    SELECT
        "CustomerID",
        AVG(month_amount)          AS avg_monthly_spend
    FROM monthly_totals
    GROUP BY "CustomerID"
), 
ordered_vals AS (
    /*  Prepare for median calculation                     */
    SELECT
        avg_monthly_spend,
        ROW_NUMBER() OVER (ORDER BY avg_monthly_spend)          AS rn,
        COUNT(*)    OVER ()                                     AS total_cnt
    FROM customer_avg
)
SELECT 
    /*  Median of customers’ average monthly spending       */
    AVG(avg_monthly_spend) AS median_avg_monthly_spend
FROM ordered_vals
WHERE  ( total_cnt % 2 = 1 AND rn = (total_cnt + 1) / 2 )          -- odd count
    OR ( total_cnt % 2 = 0 AND rn IN (total_cnt / 2, total_cnt / 2 + 1) );