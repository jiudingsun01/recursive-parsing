/* 
Aim:
1. Work only with “delivered” orders.
2. For every customer_unique_id calculate RFM:
      • Recency  : ( snapshot_date – last delivered purchase date )  in days  
                   (snapshot_date = one day after the latest delivered purchase in the whole data set)  
      • Frequency: number of delivered orders  
      • Monetary : total spend ( ∑(price + freight_value) )  
      • AvgSales : Monetary / Frequency
3. Turn each metric into quintile scores (1-5) via NTILE():  
      – Recency  → order by recency_days ASC (lower recency = better, higher score)  
      – Frequency & Monetary → order by value DESC (higher = better, higher score)  
4. Build headline RFM segments:  
      • “Champions”            : R≥4 AND F≥4 AND M≥4  
      • “Loyal”                : R≥4 AND F≥3  
      • “Potential Loyalist”   : R≥3 AND M≥3  
      • “Others”               : all remaining customers
5. Report the mean AvgSales inside each segment (rounded to 4 dp). 
*/

WITH delivered AS (
    SELECT  o."order_id",
            c."customer_unique_id",
            o."order_purchase_timestamp"
    FROM    "orders"  AS o
    JOIN    "customers" AS c
           ON c."customer_id" = o."customer_id"
    WHERE   o."order_status" = 'delivered'
),
order_values AS (
    SELECT  "order_id",
            SUM("price" + "freight_value") AS "order_value"
    FROM    "order_items"
    GROUP BY "order_id"
),
snapshot AS (
    -- one day after the last delivered purchase → reference for Recency
    SELECT DATE(MAX("order_purchase_timestamp"), '+1 day') AS "snapshot_date"
    FROM   delivered
),
customer_metrics AS (
    SELECT  d."customer_unique_id",
            MAX(d."order_purchase_timestamp")                                      AS "last_purchase_ts",
            JULIANDAY((SELECT "snapshot_date" FROM snapshot))
                - JULIANDAY(MAX(d."order_purchase_timestamp"))                     AS "recency_days",
            COUNT(DISTINCT d."order_id")                                           AS "frequency",
            SUM(ov."order_value")                                                  AS "monetary",
            SUM(ov."order_value") * 1.0 / COUNT(DISTINCT d."order_id")             AS "avg_sales"
    FROM    delivered AS d
    JOIN    order_values AS ov  ON ov."order_id" = d."order_id"
    GROUP BY d."customer_unique_id"
),
rfm_scored AS (
    SELECT  cm.*,
            -- Quintile scores for each R-F-M dimension
            NTILE(5) OVER (ORDER BY cm."recency_days" ASC)  AS "R_score",
            NTILE(5) OVER (ORDER BY cm."frequency"  DESC)   AS "F_score",
            NTILE(5) OVER (ORDER BY cm."monetary"   DESC)   AS "M_score"
    FROM    customer_metrics AS cm
),
segmented AS (
    SELECT  *,
            CASE
                WHEN R_score >= 4 AND F_score >= 4 AND M_score >= 4 THEN 'Champions'
                WHEN R_score >= 4 AND F_score >= 3                   THEN 'Loyal'
                WHEN R_score >= 3 AND M_score >= 3                   THEN 'Potential Loyalist'
                ELSE 'Others'
            END AS "RFM_segment"
    FROM    rfm_scored
)
SELECT  "RFM_segment",
        ROUND(AVG("avg_sales"), 4) AS "average_sales_per_order"
FROM    segmented
GROUP BY "RFM_segment"
ORDER BY "average_sales_per_order" DESC;