/* -------------------------------------------------------------
   RFM SEGMENTATION & AVERAGE SALES PER ORDER – DELIVERED ORDERS
   -------------------------------------------------------------
   1.  Recency  : days since the customer’s most recent delivered
                  purchase measured against a fixed analysis date
                  (dataset’s max date ≈ 2018-10-17).
        • R1_Recent   : ≤ 30 days
        • R2_Active   : 31-90 days
        • R3_Dormant  : > 90 days

   2.  Frequency : number of delivered orders made by the customer.
        • F3_High   : ≥ 4 orders
        • F2_Medium : 2-3 orders
        • F1_Low    : 1 order

   3.  Monetary  : customer’s average spend per delivered order
                  (total payments / number of orders).
        • M3_High   : avg ≥ 200 BRL
        • M2_Medium : 50 ≤ avg < 200 BRL
        • M1_Low    : avg < 50 BRL

   The final RFM segment label is built as  R*-F*-M*  (e.g., R1_Recent-F2_Medium-M3_High).

   The query below:
   • Filters only ‘delivered’ orders.
   • Computes Recency (days), Frequency, Monetary (total spend) per customer_unique_id.
   • Derives the three R, F, M labels and concatenates them into a single segment.
   • Calculates the average sales per order (Monetary / Frequency) for each customer.
   • Returns, for every distinct RFM segment, the number of customers and the
     mean of those customers’ average sales per order (rounded to 4 decimals).
---------------------------------------------------------------- */

WITH delivered AS (
    SELECT
        c.customer_unique_id,
        o.order_id,
        o.order_purchase_timestamp,
        op.payment_value
    FROM orders AS o
    JOIN customers AS c
        ON o.customer_id = c.customer_id
    JOIN order_payments AS op
        ON op.order_id = o.order_id
    WHERE o.order_status = 'delivered'
),
rfm AS (
    SELECT
        customer_unique_id,
        CAST((julianday('2018-10-17') - julianday(MAX(order_purchase_timestamp))) AS INTEGER) AS recency_days,
        COUNT(DISTINCT order_id) AS frequency,
        SUM(payment_value) AS monetary
    FROM delivered
    GROUP BY customer_unique_id
),
rfm_scored AS (
    SELECT
        customer_unique_id,
        recency_days,
        frequency,
        monetary,
        monetary * 1.0 / frequency AS avg_sales_per_order,
        CASE
            WHEN recency_days <= 30 THEN 'R1_Recent'
            WHEN recency_days <= 90 THEN 'R2_Active'
            ELSE 'R3_Dormant'
        END AS r_segment,
        CASE
            WHEN frequency >= 4 THEN 'F3_High'
            WHEN frequency >= 2 THEN 'F2_Medium'
            ELSE 'F1_Low'
        END AS f_segment,
        CASE
            WHEN (monetary * 1.0 / frequency) >= 200 THEN 'M3_High'
            WHEN (monetary * 1.0 / frequency) >= 50 THEN 'M2_Medium'
            ELSE 'M1_Low'
        END AS m_segment
    FROM rfm
),
rfm_segmented AS (
    SELECT
        customer_unique_id,
        avg_sales_per_order,
        r_segment || '-' || f_segment || '-' || m_segment AS rfm_segment
    FROM rfm_scored
)
SELECT
    rfm_segment,
    COUNT(DISTINCT customer_unique_id)                 AS customers,
    ROUND(AVG(avg_sales_per_order), 4)                 AS avg_sales_per_order
FROM rfm_segmented
GROUP BY rfm_segment
ORDER BY avg_sales_per_order DESC;