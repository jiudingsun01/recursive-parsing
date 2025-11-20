/* -----------------------------------------------------------
RFM segmentation & average sales per order (delivered orders)

1. delivered_orders  : all “delivered” orders with payments +
                       customer_unique_id.
2. customer_metrics  : per-customer R, F, M raw values  
   – Recency = days since last purchase to the MOST RECENT
     purchase date observed in the data set.  
   – Frequency = # delivered orders.  
   – Monetary  = total spend (sum of payment_value).  
   – avg_sales_per_order = Monetary / Frequency.
3. recency_calc      : derives recency_days.
4. scored            : quartile scores (1-4) via NTILE(4)  
   * R_score : 4 = most recent (lowest recency_days).  
   * F_score & M_score : 4 = highest frequency / spend.
5. segmented         : maps triple (R,F,M) into business-oriented
   segment names (Champions, Loyal Customers, etc.).
6. Final SELECT      : for every RFM segment report:
      • number of customers in it,
      • average of their avg_sales_per_order.

----------------------------------------------------------- */
WITH delivered_orders AS (
    SELECT  o."order_id",
            o."order_purchase_timestamp",
            c."customer_unique_id",
            p."payment_value"
    FROM    "orders"          AS o
    JOIN    "order_payments"  AS p ON p."order_id"   = o."order_id"
    JOIN    "customers"       AS c ON c."customer_id" = o."customer_id"
    WHERE   o."order_status" = 'delivered'
),
customer_metrics AS (
    SELECT  "customer_unique_id",
            MAX("order_purchase_timestamp")                AS last_purchase_ts,
            COUNT(DISTINCT "order_id")                     AS frequency,
            SUM("payment_value")                           AS monetary,
            SUM("payment_value") * 1.0 /
            COUNT(DISTINCT "order_id")                     AS avg_sales_per_order
    FROM    delivered_orders
    GROUP BY "customer_unique_id"
),
reference AS (                  -- latest purchase in entire data set
    SELECT MAX(last_purchase_ts) AS max_ts FROM customer_metrics
),
recency_calc AS (
    SELECT  cm.*,
            CAST(julianday((SELECT max_ts FROM reference))
                 - julianday(cm.last_purchase_ts) AS INTEGER) AS recency_days
    FROM    customer_metrics AS cm
),
scored AS (                      -- quartile scores 1-4
    SELECT *,
           5 - NTILE(4) OVER (ORDER BY recency_days)         AS R_score,
           NTILE(4)  OVER (ORDER BY frequency DESC)          AS F_score,
           NTILE(4)  OVER (ORDER BY monetary  DESC)          AS M_score
    FROM   recency_calc
),
segmented AS (
    SELECT
        "customer_unique_id",
        R_score, F_score, M_score,
        avg_sales_per_order,
        CASE
            WHEN R_score = 4 AND F_score = 4 AND M_score = 4 THEN 'Champions'
            WHEN R_score >= 3 AND F_score >= 3 AND M_score >= 3 THEN 'Loyal Customers'
            WHEN R_score = 4 AND F_score <= 2 THEN 'Potential Loyalists'
            WHEN R_score = 3 AND F_score <= 2 THEN 'Recent Customers'
            WHEN R_score <= 2 AND F_score >= 3 THEN 'At Risk'
            ELSE 'Others'
        END AS RFM_segment
    FROM   scored
)
SELECT  RFM_segment,
        COUNT(*)                                   AS customers_in_segment,
        ROUND(AVG(avg_sales_per_order), 2)         AS avg_sales_per_order_segment
FROM    segmented
GROUP BY RFM_segment
ORDER BY avg_sales_per_order_segment DESC;