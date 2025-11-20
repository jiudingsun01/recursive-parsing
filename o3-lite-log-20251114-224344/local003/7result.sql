/* -----------------------------------------------------------
   1) Keep only delivered orders and bring the customer_unique_id
      together with the amount actually paid for each order
-------------------------------------------------------------*/
WITH delivered_orders AS (
    SELECT  o.order_id,
            o.customer_id,
            o.order_purchase_timestamp
    FROM    orders o
    WHERE   o.order_status = 'delivered'
),
order_values AS (                         -- total value paid for each order
    SELECT  op.order_id,
            SUM(op.payment_value) AS payment_value
    FROM    order_payments op
    GROUP BY op.order_id
),
orders_enriched AS (
    SELECT  c.customer_unique_id,
            d.order_purchase_timestamp,
            ov.payment_value
    FROM    delivered_orders d
    JOIN    customers c   ON c.customer_id = d.customer_id
    JOIN    order_values ov ON ov.order_id  = d.order_id
)

/* -----------------------------------------------------------
   2) Build the three classic RFM metrics per customer
-------------------------------------------------------------*/
,customer_rfm_base AS (
    SELECT  customer_unique_id,
            MAX(order_purchase_timestamp)                      AS last_order_date,
            COUNT(*)                                           AS frequency,
            SUM(payment_value)                                 AS monetary
    FROM    orders_enriched
    GROUP BY customer_unique_id
)

/* reference date for the whole base = latest delivered purchase */
,reference_date AS (
    SELECT MAX(last_order_date) AS ref_date
    FROM   customer_rfm_base
)

/* -----------------------------------------------------------
   3) Score each metric and label the customer with an RFM segment
      – Recency score:   ≤30 days = 3 | 31-90 = 2 | >90 = 1
      – Frequency score: ≥5 orders = 3 | 2-4 = 2 | 1 = 1
      – Monetary score:  ≥1000 = 3 | 300-999.99 = 2 | <300 = 1
      – Segment rules:
        • 333 → Champions
        • R=3 & F≥2 → Loyal Customers
        • R=2 & F≥2 → Potential Loyalist
        • R=3 only   → Recent Customers
        • everything else → Others
-------------------------------------------------------------*/
,customer_rfm AS (
    SELECT  b.customer_unique_id,
            /* ----- recency in days ----- */
            CAST(julianday(r.ref_date) - julianday(b.last_order_date) AS INTEGER) AS recency_days,
            b.frequency,
            b.monetary,
            /* average sales per order for this customer */
            (b.monetary*1.0 / b.frequency)                            AS avg_sales_per_order,

            /* R, F, M scores */
            CASE
                WHEN julianday(r.ref_date) - julianday(b.last_order_date) <= 30  THEN 3
                WHEN julianday(r.ref_date) - julianday(b.last_order_date) <= 90  THEN 2
                ELSE 1
            END AS r_score,

            CASE
                WHEN b.frequency >= 5  THEN 3
                WHEN b.frequency >= 2  THEN 2
                ELSE 1
            END AS f_score,

            CASE
                WHEN b.monetary >= 1000 THEN 3
                WHEN b.monetary >=  300 THEN 2
                ELSE 1
            END AS m_score
    FROM    customer_rfm_base b
    CROSS JOIN reference_date r
),

customer_segmented AS (
    SELECT  customer_unique_id,
            avg_sales_per_order,
            CASE
                WHEN r_score = 3 AND f_score = 3 AND m_score = 3                 THEN 'Champions'
                WHEN r_score = 3 AND f_score >= 2                                THEN 'Loyal Customers'
                WHEN r_score = 2 AND f_score >= 2                                THEN 'Potential Loyalist'
                WHEN r_score = 3                                                 THEN 'Recent Customers'
                ELSE 'Others'
            END AS rfm_segment
    FROM    customer_rfm
)

/* -----------------------------------------------------------
   4) Compare the average ticket (average sales per order)
      across the RFM segments
-------------------------------------------------------------*/
SELECT  rfm_segment,
        COUNT(DISTINCT customer_unique_id)                    AS num_customers,
        ROUND(AVG(avg_sales_per_order), 4)                    AS avg_sales_per_order
FROM    customer_segmented
GROUP BY rfm_segment
ORDER BY avg_sales_per_order DESC;