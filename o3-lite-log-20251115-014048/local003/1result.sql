/* ---------------------------------------------------------------
   RFM SEGMENTATION & AVERAGE SALES PER ORDER – DELIVERED ONLY
   ---------------------------------------------------------------
   1. Keep only orders with status = 'delivered'.
   2. For every customer_unique_id compute:
        • Recency  : Days between last purchase date and the most
                     recent purchase date in the whole delivered set
                     (lower days → more recent).
        • Frequency: Number of delivered orders.
        • Monetary : Total paid value of those delivered orders.
   3. Convert each R, F, M metric to a 4-point score (4 = best):
        • r_score = 4 (most recent) … 1 (least recent) via NTILE(4)
          over ascending recency_days, then reversed (5 - ntile).
        • f_score = 1 … 4 via NTILE(4) over descending frequency.
        • m_score = 1 … 4 via NTILE(4) over descending monetary.
      The combined 3-digit string rfm_segment = r_score||f_score||m_score.
   4. For every customer, compute average_order_value = monetary / frequency.
   5. Aggregate by rfm_segment and report:
        – number of customers in the segment,
        – average of customers’ average_order_value
          (i.e., average sales per order within the segment).
------------------------------------------------------------------- */
WITH delivered_orders AS (
    SELECT
        o."order_id",
        o."customer_id",
        o."order_purchase_timestamp"
    FROM "orders" o
    WHERE o."order_status" = 'delivered'
),
-- reference date for recency (most recent delivered purchase)
max_purchase AS (
    SELECT MAX(DATE("order_purchase_timestamp")) AS max_date
    FROM delivered_orders
),
customer_stats AS (
    SELECT
        c."customer_unique_id",
        MAX(DATE(d."order_purchase_timestamp"))                        AS last_purchase_date,
        -- Recency in days (how many days since last purchase)
        JULIANDAY((SELECT max_date FROM max_purchase))
        - JULIANDAY(MAX(DATE(d."order_purchase_timestamp")))           AS recency_days,
        COUNT(*)                                                       AS frequency,
        SUM(op."payment_value")                                        AS monetary
    FROM delivered_orders       d
    JOIN "customers"            c  ON c."customer_id" = d."customer_id"
    JOIN "order_payments"       op ON op."order_id"   = d."order_id"
    GROUP BY c."customer_unique_id"
),
rfm_scored AS (
    SELECT
        cs.*,
        /* Recency score: smaller recency_days is better → reverse the quartile */
        (5 - NTILE(4) OVER (ORDER BY cs.recency_days ASC))  AS r_score,
        NTILE(4) OVER (ORDER BY cs.frequency  DESC)         AS f_score,
        NTILE(4) OVER (ORDER BY cs.monetary   DESC)         AS m_score
    FROM customer_stats cs
),
customer_rfm AS (
    SELECT
        customer_unique_id,
        recency_days,
        frequency,
        monetary,
        r_score,
        f_score,
        m_score,
        CAST(r_score AS TEXT) || CAST(f_score AS TEXT) || CAST(m_score AS TEXT) AS rfm_segment,
        monetary * 1.0 / frequency AS avg_order_value
    FROM rfm_scored
),
segment_aggregation AS (
    SELECT
        rfm_segment,
        COUNT(*)                       AS customers_in_segment,
        ROUND(AVG(avg_order_value),4)  AS avg_sales_per_order
    FROM customer_rfm
    GROUP BY rfm_segment
)
SELECT *
FROM segment_aggregation
ORDER BY rfm_segment;