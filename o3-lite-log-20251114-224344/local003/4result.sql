/* ------------------------------------------------------------
   Average sales per order within RFM segments
   – Only “delivered” orders are considered.
   – Recency (R) = days between each customer’s latest purchase
     and the most recent purchase found in the data set.
   – Frequency (F) = number of delivered orders per customer.
   – Monetary (M) = total amount paid (order_payments.value)
     by the customer on delivered orders.
   – R, F & M are each split into quartiles with NTILE(4):
       • R_score = 4 (most recent) … 1 (least recent)
       • F_score & M_score = 4 (highest) … 1 (lowest)
   – RFM segment rules
       4-4-4               → “Champions”
       ≥3-≥3-≥3            → “Loyal”
       ≥2-≥2-≥2            → “Potential”
       otherwise           → “Needs Attention”
   – For every customer the average sales per order is
     Monetary / Frequency.  
   – The final result compares the mean of that value
     across segments.
------------------------------------------------------------ */
WITH delivered_orders AS (
    SELECT
        o.order_id,
        o.customer_id,
        DATE(o.order_purchase_timestamp)     AS purchase_date
    FROM orders o
    WHERE o.order_status = 'delivered'
),
payments AS (
    SELECT
        op.order_id,
        SUM(op.payment_value) AS payment_value
    FROM order_payments op
    GROUP BY op.order_id
),
orders_payments AS (
    SELECT
        d.order_id,
        d.customer_id,
        d.purchase_date,
        p.payment_value
    FROM delivered_orders d
    JOIN payments p USING (order_id)
),
customer_level AS (
    SELECT
        c.customer_unique_id,
        MAX(op.purchase_date)              AS last_purchase_date,
        COUNT(*)                           AS frequency,
        SUM(op.payment_value)              AS monetary
    FROM orders_payments op
    JOIN customers c
      ON c.customer_id = op.customer_id
    GROUP BY c.customer_unique_id
),
with_recency AS (
    SELECT
        cl.*,
        /* recency in days up to the last purchase observed in data */
        (julianday(
             (SELECT MAX(purchase_date) FROM orders_payments)
         ) - julianday(cl.last_purchase_date)) AS recency_days
    FROM customer_level cl
),
scored AS (
    SELECT
        customer_unique_id,
        recency_days,
        frequency,
        monetary,
        /* quartile-based R, F, M scores */
        5 - NTILE(4) OVER (ORDER BY recency_days)        AS R_score,
        NTILE(4)  OVER (ORDER BY frequency DESC)         AS F_score,
        NTILE(4)  OVER (ORDER BY monetary  DESC)         AS M_score
    FROM with_recency
),
segmented AS (
    SELECT
        *,
        CASE
            WHEN R_score = 4 AND F_score = 4 AND M_score = 4   THEN 'Champions'
            WHEN R_score >= 3 AND F_score >= 3 AND M_score >= 3 THEN 'Loyal'
            WHEN R_score >= 2 AND F_score >= 2 AND M_score >= 2 THEN 'Potential'
            ELSE 'Needs Attention'
        END                                                  AS segment,
        monetary * 1.0 / frequency                           AS avg_sales_per_order
    FROM scored
)
SELECT
    segment,
    ROUND(AVG(avg_sales_per_order), 4)  AS segment_avg_sales_per_order,
    COUNT(*)                            AS customers_in_segment
FROM segmented
GROUP BY segment
ORDER BY segment;