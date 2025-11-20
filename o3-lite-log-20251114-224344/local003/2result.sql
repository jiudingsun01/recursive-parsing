/* ------------------------------------------------------------
   1. Bring only “delivered” orders, already linked to the
      corresponding customer_unique_id and payment_value
-------------------------------------------------------------*/
WITH delivered_orders AS (
    SELECT  o.order_id,
            o.order_purchase_timestamp,
            c.customer_unique_id,
            op.payment_value
    FROM    orders           AS o
    JOIN    customers        AS c  ON c.customer_id = o.customer_id
    JOIN    order_payments   AS op ON op.order_id   = o.order_id
    WHERE   o.order_status = 'delivered'
),

/* ------------------------------------------------------------
   2. Anchor date for “Recency”  -> last purchase in the base
-------------------------------------------------------------*/
reference_date AS (
    SELECT MAX(order_purchase_timestamp) AS max_date
    FROM   delivered_orders
),

/* ------------------------------------------------------------
   3. Classical RFM metrics per customer
-------------------------------------------------------------*/
customer_rfm AS (
    SELECT  customer_unique_id,
            MAX(order_purchase_timestamp)                            AS last_purchase,
            ROUND( julianday( (SELECT max_date FROM reference_date) )
                 - julianday( MAX(order_purchase_timestamp) ), 0)    AS recency_days,
            COUNT(DISTINCT order_id)                                 AS frequency,
            SUM(payment_value)                                       AS monetary
    FROM    delivered_orders
    GROUP BY customer_unique_id
),

/* ------------------------------------------------------------
   4. Turn the raw R, F, M measures into simple 4-level scores.
      (The thresholds can easily be tuned; they represent typical
      quartile-like cuts.)
-------------------------------------------------------------*/
scored_rfm AS (
    SELECT  customer_unique_id,
            recency_days,
            frequency,
            monetary,

            /* R – the smaller, the better */
            CASE
                 WHEN recency_days <=  30 THEN 4
                 WHEN recency_days <=  90 THEN 3
                 WHEN recency_days <= 180 THEN 2
                 ELSE                         1
            END AS r_score,

            /* F – the larger, the better */
            CASE
                 WHEN frequency >= 10 THEN 4
                 WHEN frequency >=  5 THEN 3
                 WHEN frequency >=  2 THEN 2
                 ELSE                   1
            END AS f_score,

            /* M – the larger, the better */
            CASE
                 WHEN monetary >= 1000 THEN 4
                 WHEN monetary >=  500 THEN 3
                 WHEN monetary >=  100 THEN 2
                 ELSE                     1
            END AS m_score
    FROM    customer_rfm
),

/* ------------------------------------------------------------
   5. Map the individual R/F/M score triplets to business-friendly
      segments (a concise, illustrative set)
-------------------------------------------------------------*/
rfm_segments AS (
    SELECT  customer_unique_id,
            r_score, f_score, m_score,
            CASE
                WHEN r_score = 4 AND f_score = 4 AND m_score >= 3
                     THEN 'Champions'
                WHEN r_score >= 3 AND f_score >= 3
                     THEN 'Loyal Customers'
                WHEN r_score = 4 AND f_score <= 2
                     THEN 'Recent Customers'
                WHEN r_score = 1 AND f_score >= 3 AND m_score >= 3
                     THEN 'At Risk'
                ELSE 'Others'
            END AS rfm_segment
    FROM    scored_rfm
),

/* ------------------------------------------------------------
   6. Sales efficiency for every customer
-------------------------------------------------------------*/
sales_per_customer AS (
    SELECT  customer_unique_id,
            COUNT(DISTINCT order_id)                          AS n_orders,
            SUM(payment_value)                                AS total_spent,
            (SUM(payment_value) * 1.0) / COUNT(DISTINCT order_id)
                                                             AS avg_sales_per_order
    FROM    delivered_orders
    GROUP BY customer_unique_id
)

/* ------------------------------------------------------------
   7. Average sales per order inside each RFM segment
-------------------------------------------------------------*/
SELECT  rs.rfm_segment,
        ROUND( AVG(sc.avg_sales_per_order), 4 ) AS avg_sales_per_order
FROM    rfm_segments          AS rs
JOIN    sales_per_customer    AS sc  USING (customer_unique_id)
GROUP  BY rs.rfm_segment
ORDER  BY avg_sales_per_order DESC;