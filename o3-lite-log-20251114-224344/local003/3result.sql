/*   RFM ANALYSIS WITH AVERAGE SALES PER ORDER (SQLite)

     – Recency  : Days between the most recent purchase in the whole dataset
                  (max order_purchase_timestamp) and the customer’s last
                  delivered purchase (smaller = more recent).

     – Frequency: Number of delivered orders per customer.

     – Monetary : Total spend (sum of payment_value) per customer.

     – Scoring  : Each metric is split into terciles with NTILE(3)
                  3 = “High / Best”, 2 = “Medium”, 1 = “Low”.
                  • Recency scored on ascending order  (low days = high score)
                  • Frequency & Monetary scored on descending order
                    (high value = high score)

     – RFM-segment: concatenation of the three scores (e.g., 331, 123 …).

     – Average sales per order for a customer = SUM(payment_value) / COUNT(orders).
       The query below returns, for every RFM segment, the number of customers it
       contains and the mean of those customers’ average sales per order,
       allowing comparison of purchasing power across segments. */

WITH delivered_orders AS (            -- only ‘delivered’ orders + customer_unique_id
    SELECT  o."order_id",
            o."order_purchase_timestamp",
            c."customer_unique_id"
    FROM    "orders"    o
    JOIN    "customers" c ON o."customer_id" = c."customer_id"
    WHERE   o."order_status" = 'delivered'
),
order_values AS (                     -- money actually paid per order
    SELECT  op."order_id",
            SUM(op."payment_value") AS order_value
    FROM    "order_payments" op
    GROUP BY op."order_id"
),
customer_orders AS (                  -- one row per delivered order
    SELECT  d."customer_unique_id",
            d."order_id",
            d."order_purchase_timestamp",
            ov.order_value
    FROM    delivered_orders d
    JOIN    order_values     ov USING ("order_id")
),
customer_rfm AS (                     -- raw R, F, M + average sales per order
    SELECT
        co."customer_unique_id",
        julianday( (SELECT MAX("order_purchase_timestamp") FROM delivered_orders) )
          - julianday( MAX(co."order_purchase_timestamp") )               AS recency_days,
        COUNT(co."order_id")                                              AS frequency,
        SUM(co.order_value)                                               AS monetary,
        AVG(co.order_value)                                               AS avg_sales_per_order
    FROM    customer_orders co
    GROUP BY co."customer_unique_id"
),
rfm_scored AS (                       -- assign tercile-based scores
    SELECT  *,
            NTILE(3) OVER (ORDER BY recency_days  ASC)  AS R_score,  -- 3 = most recent
            NTILE(3) OVER (ORDER BY frequency     DESC) AS F_score,  -- 3 = most frequent
            NTILE(3) OVER (ORDER BY monetary      DESC) AS M_score   -- 3 = highest spend
    FROM    customer_rfm
),
rfm_segment AS (                      -- build segment label
    SELECT  customer_unique_id,
            recency_days,
            frequency,
            monetary,
            avg_sales_per_order,
            R_score,
            F_score,
            M_score,
            printf('%d%d%d', R_score, F_score, M_score) AS RFM_segment
    FROM    rfm_scored
),
segment_average_sales AS (            -- aggregate by segment
    SELECT  RFM_segment,
            COUNT(DISTINCT customer_unique_id)          AS customers_in_segment,
            AVG(avg_sales_per_order)                    AS segment_avg_sales_per_order
    FROM    rfm_segment
    GROUP BY RFM_segment
)
SELECT
    RFM_segment,
    customers_in_segment,
    ROUND(segment_avg_sales_per_order, 4) AS segment_avg_sales_per_order
FROM   segment_average_sales
ORDER  BY segment_avg_sales_per_order DESC;