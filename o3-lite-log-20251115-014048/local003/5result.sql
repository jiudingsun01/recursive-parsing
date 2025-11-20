/* ---------------------------------------------------------------
   RFM SEGMENTATION & AVERAGE SALES-PER-ORDER BY SEGMENT
   ---------------------------------------------------------------
   1. Keep only *delivered* orders.
   2. Build per–customer metrics
        • Recency  : days since last delivered purchase
                     (reference date = most-recent delivered purchase
                     found in the whole data set).
        • Frequency: total number of delivered orders.
        • Monetary : total spend on delivered orders.
        • Avg-Sale : Monetary / Frequency.
   3. Score each customer on the three R-F-M dimensions
        R_score : 4 (≤30d) | 3 (31-90d) | 2 (91-180d) | 1 (>180d)
        F_score : 4 (≥5 orders) | 3 (3-4) | 2 (2) | 1 (1)
        M_score : 4 (≥1000) | 3 (500-999.99) | 2 (200-499.99) | 1 (<200)
      (amounts are in Brazilian Reais, matching the dataset currency).
   4. Concatenate the three scores to form an RFM segment code
      (e.g., 444 = best customers, 111 = least valuable).
   5. Aggregate by segment and report the mean “average sale per order”
      across customers inside each segment.
-------------------------------------------------------------------*/

WITH max_purchase AS (
    SELECT DATE(MAX("order_purchase_timestamp")) AS max_date
    FROM   "orders"
    WHERE  "order_status" = 'delivered'
),
delivered_orders AS (
    SELECT  o."order_id",
            c."customer_unique_id",
            DATE(o."order_purchase_timestamp")       AS purchase_date,
            op."payment_value"
    FROM    "orders"          AS o
    JOIN    "order_payments"  AS op ON op."order_id"  = o."order_id"
    JOIN    "customers"       AS c  ON c."customer_id"= o."customer_id"
    WHERE   o."order_status" = 'delivered'
),
customer_rfm AS (
    SELECT
        d."customer_unique_id",
        MAX(d.purchase_date)                                          AS last_purchase_date,
        CAST( julianday((SELECT max_date FROM max_purchase))
              - julianday( MAX(d.purchase_date) )                     AS INTEGER) AS recency_days,
        COUNT(DISTINCT d."order_id")                                  AS frequency,
        SUM(d."payment_value")                                        AS monetary,
        SUM(d."payment_value") * 1.0 / COUNT(DISTINCT d."order_id")   AS avg_sale_per_order
    FROM   delivered_orders d
    GROUP  BY d."customer_unique_id"
),
scored_rfm AS (
    SELECT
        *,
        /* --- Recency score (R) --- */
        CASE
            WHEN recency_days <= 30  THEN 4
            WHEN recency_days <= 90  THEN 3
            WHEN recency_days <= 180 THEN 2
            ELSE 1
        END AS R_score,
        /* --- Frequency score (F) --- */
        CASE
            WHEN frequency >= 5 THEN 4
            WHEN frequency >= 3 THEN 3
            WHEN frequency = 2 THEN 2
            ELSE 1
        END AS F_score,
        /* --- Monetary score (M) --- */
        CASE
            WHEN monetary >= 1000            THEN 4
            WHEN monetary >= 500             THEN 3
            WHEN monetary >= 200             THEN 2
            ELSE 1
        END AS M_score
    FROM customer_rfm
),
rfm_segments AS (
    SELECT
        customer_unique_id,
        avg_sale_per_order,
        CAST(R_score AS TEXT) || CAST(F_score AS TEXT) || CAST(M_score AS TEXT) AS segment_code
    FROM   scored_rfm
)
SELECT
       segment_code                       AS rfm_segment,
       COUNT(*)                           AS customers_in_segment,
       ROUND(AVG(avg_sale_per_order), 2)  AS avg_sale_per_order
FROM   rfm_segments
GROUP  BY segment_code
ORDER  BY avg_sale_per_order DESC, segment_code;