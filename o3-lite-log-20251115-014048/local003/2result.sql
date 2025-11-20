/*   RFM segmentation & average sales per order (delivered orders only)

     Recency  (days since last purchase, compared with the most recent
               delivered purchase in the whole data set):
          R1:  <= 30 days
          R2:  31 – 90 days
          R3:  91 – 180 days
          R4:  >  180 days

     Frequency (number of delivered orders per customer):
          F1:  1 order
          F2:  2 – 3 orders
          F3:  4 – 5 orders
          F4:  > 5 orders

     For every customer_unique_id:
          – Recency  =  global_max_purchase_date − customer_last_purchase_date
          – Frequency =  count of distinct delivered orders
          – Monetary (total_spend) =  Σ payment_value of delivered orders
          – Avg Sales per Order = total_spend / frequency

     The final output shows each distinct (Recency-Frequency) RFM segment
     and the average of “Avg Sales per Order” for customers in that segment.
*/

WITH delivered AS (   -- all delivered orders joined to customers
    SELECT  o.order_id,
            c.customer_unique_id,
            date(o.order_purchase_timestamp) AS purchase_date
    FROM    orders   AS o
    JOIN    customers AS c ON c.customer_id = o.customer_id
    WHERE   o.order_status = 'delivered'
),
ref_date AS (         -- most recent delivered purchase in the dataset
    SELECT date(MAX(purchase_date)) AS max_date
    FROM   delivered
),
cust_metrics AS (     -- R, F, M and Avg-sales per customer
    SELECT
        d.customer_unique_id,
        -- Recency in days
        julianday((SELECT max_date FROM ref_date)) - julianday(MAX(d.purchase_date)) AS recency_days,
        COUNT(DISTINCT d.order_id)                                                   AS frequency,
        SUM(op.payment_value)                                                        AS total_spend,
        SUM(op.payment_value)*1.0 / COUNT(DISTINCT d.order_id)                       AS avg_sales_per_order
    FROM   delivered AS d
    JOIN   order_payments AS op ON op.order_id = d.order_id
    GROUP  BY d.customer_unique_id
),
cust_rfm AS (         -- assign R & F segment tags
    SELECT
        customer_unique_id,
        avg_sales_per_order,
        CASE
             WHEN recency_days <= 30  THEN 'R1:<=30d'
             WHEN recency_days <= 90  THEN 'R2:31-90d'
             WHEN recency_days <= 180 THEN 'R3:91-180d'
             ELSE                          'R4:>180d'
        END                                              AS recency_segment,
        CASE
             WHEN frequency = 1                 THEN 'F1:1'
             WHEN frequency BETWEEN 2 AND 3     THEN 'F2:2-3'
             WHEN frequency BETWEEN 4 AND 5     THEN 'F3:4-5'
             ELSE                                    'F4:>5'
        END                                              AS frequency_segment
    FROM   cust_metrics
)
-- Aggregate to compare average sales across RFM segments
SELECT
       recency_segment || '-' || frequency_segment       AS rfm_segment,
       COUNT(*)                                          AS customers_in_segment,
       ROUND(AVG(avg_sales_per_order), 4)                AS avg_sales_per_order
FROM   cust_rfm
GROUP  BY recency_segment, frequency_segment
ORDER BY recency_segment, frequency_segment;