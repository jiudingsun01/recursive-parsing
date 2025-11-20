/* -------------------------------------------------------------
   RFM SEGMENTATION & AVERAGE SALES-PER-ORDER COMPARISON
   -------------------------------------------------------------
   1.  ONLY “delivered” orders are used.
   2.  Recency (R) = # of days since the shopper’s most-recent
       purchase, where “today” is defined as one day after the
       latest delivered purchase in the data set.
          recency_days = julianday(ref_date) – julianday(last_buy)
   3.  For each customer_unique_id we calculate:
        • recency_days
        • frequency  = total delivered orders
        • monetary   = total spend (Σ payment_value)
        • avg_order_value = monetary / frequency
   4.  R, F, M are each split into quartiles with NTILE(4):
        • Recency: lower days → better, so score = 5 – ntile
        • Frequency: more orders → better,   score = ntile
        • Monetary : more spend  → better,   score = ntile
   5.  RFM segment = concatenation of the three 1-to-4 scores
       (e.g., “444” = best, “111” = least).
   6.  For every segment we report:
        • number of customers in the segment
        • average of customers’ avg_order_value
   ------------------------------------------------------------- */
WITH delivered_orders AS (
    SELECT  o."order_id",
            c."customer_unique_id",
            DATE(o."order_purchase_timestamp") AS purchase_date
    FROM    "orders"    AS o
    JOIN    "customers" AS c ON c."customer_id" = o."customer_id"
    WHERE   o."order_status" = 'delivered'
),
order_values AS (
    SELECT  op."order_id",
            SUM(op."payment_value") AS order_value
    FROM    "order_payments" op
    GROUP BY op."order_id"
),
orders_enriched AS (
    SELECT  d.customer_unique_id,
            d.order_id,
            d.purchase_date,
            ov.order_value
    FROM    delivered_orders d
    JOIN    order_values   ov ON ov.order_id = d.order_id
),
ref_date AS (                     -- analysis “today” = 1 day after last purchase
    SELECT DATE(MAX(purchase_date), '+1 day') AS analysis_date
    FROM   orders_enriched
),
customer_metrics AS (
    SELECT  oe.customer_unique_id,
            CAST( julianday( (SELECT analysis_date FROM ref_date) )
                - julianday( MAX(oe.purchase_date) ) AS INTEGER)     AS recency_days,
            COUNT(oe.order_id)                                       AS frequency,
            SUM(oe.order_value)                                      AS monetary,
            AVG(oe.order_value)                                      AS avg_order_value
    FROM    orders_enriched oe
    GROUP BY oe.customer_unique_id
),
scored AS (
    SELECT  cm.*,
            /* Quartile based scores (1 = lowest quartile, 4 = highest) */
            5 - NTILE(4) OVER (ORDER BY cm.recency_days ASC) AS r_score, -- invert: low recency → high score
            NTILE(4)  OVER (ORDER BY cm.frequency     ASC) AS f_score,   -- more orders → higher score
            NTILE(4)  OVER (ORDER BY cm.monetary      ASC) AS m_score    -- more spend  → higher score
    FROM    customer_metrics cm
),
segments AS (
    SELECT  customer_unique_id,
            avg_order_value,
            CAST(r_score AS TEXT) || CAST(f_score AS TEXT) || CAST(m_score AS TEXT) AS rfm_segment
    FROM    scored
)
SELECT  rfm_segment,
        COUNT(DISTINCT customer_unique_id)        AS customers_in_segment,
        ROUND(AVG(avg_order_value), 4)            AS average_sales_per_order
FROM    segments
GROUP BY rfm_segment
ORDER BY rfm_segment;