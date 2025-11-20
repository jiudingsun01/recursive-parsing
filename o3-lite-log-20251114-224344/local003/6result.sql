/* -----------------------------------------------------------
   RFM CALCULATION & AVERAGE SALES PER ORDER – SQLITE DIALECT
   -----------------------------------------------------------
   1. Recency  : # days between a customer’s most recent
                 delivered purchase (last_purchase_date) and the
                 overall most recent delivered purchase date in
                 the data set.

   2. Frequency: # of delivered orders the customer has placed.

   3. Monetary : Total value (SUM(payment_value)) of all the
                 customer’s delivered orders.

   4. Scoring  : Each metric is split into tertiles (NTILE(3)):
        – Recency  (ascending) → r_bucket 1 = most recent,
                                 3 = least recent.
        – Frequency (descending) & Monetary (descending)
                     → bucket 1 = highest, 3 = lowest.
        – Convert buckets to scores so that 3 = “best”:
                r_score = 4-r_bucket
                f_score = 4-f_bucket
                m_score = 4-m_bucket
        – RFM segment = concatenation of the three scores
          (e.g., 333 = best across all, 111 = worst).

   5. Average sales per order: monetary / frequency.

   The query below produces, for every RFM segment, the average
   sales per order (rounded to 4 decimals) considering only
   orders whose status = 'delivered'.
   ----------------------------------------------------------- */
WITH
-- 1) Keep only delivered orders & attach customer_unique_id
delivered_orders AS (
    SELECT  o.order_id,
            c.customer_unique_id,
            DATE(o.order_purchase_timestamp) AS purchase_date
    FROM    orders   AS o
    JOIN    customers AS c
           ON c.customer_id = o.customer_id
    WHERE   o.order_status = 'delivered'
),
-- 2) Aggregate payments to get monetary value per order
order_payments_sum AS (
    SELECT  order_id,
            SUM(payment_value) AS order_value
    FROM    order_payments
    GROUP BY order_id
),
-- 3) Build base R, F, M table per customer_unique_id
rfm_base AS (
    SELECT
        d.customer_unique_id,
        MAX(d.purchase_date)                                                   AS last_purchase_date,
        CAST( julianday( (SELECT MAX(purchase_date) FROM delivered_orders) )
              - julianday( MAX(d.purchase_date) ) AS INTEGER )                 AS recency,
        COUNT(DISTINCT d.order_id)                                             AS frequency,
        SUM(op.order_value)                                                    AS monetary
    FROM    delivered_orders      AS d
    JOIN    order_payments_sum    AS op
           ON op.order_id = d.order_id
    GROUP BY d.customer_unique_id
),
-- 4) Assign R, F, M tertile buckets
rfm_scored AS (
    SELECT
        rb.*,
        NTILE(3) OVER (ORDER BY recency  ASC)  AS r_bucket,   -- 1 = most recent
        NTILE(3) OVER (ORDER BY frequency DESC) AS f_bucket,  -- 1 = most frequent
        NTILE(3) OVER (ORDER BY monetary  DESC) AS m_bucket   -- 1 = highest spend
    FROM    rfm_base rb
),
-- 5) Translate buckets into scores (3 = best) & build segment code
rfm_segmented AS (
    SELECT
        customer_unique_id,
        recency,
        frequency,
        monetary,
        monetary * 1.0 / frequency                              AS avg_sales_per_order,
        (4 - r_bucket)                                          AS r_score,
        (4 - f_bucket)                                          AS f_score,
        (4 - m_bucket)                                          AS m_score,
        CAST(4 - r_bucket AS TEXT) ||
        CAST(4 - f_bucket AS TEXT) ||
        CAST(4 - m_bucket AS TEXT)                              AS rfm_segment
    FROM    rfm_scored
)
-- 6) Average sales per order by RFM segment
SELECT
    rfm_segment,
    ROUND(AVG(avg_sales_per_order), 4) AS avg_sales_per_order
FROM
    rfm_segmented
GROUP BY
    rfm_segment
ORDER BY
    rfm_segment;