/* -----------------------------------------------------------------
   1. Bring only *delivered* orders and associate their payments
-------------------------------------------------------------------*/
WITH delivered_orders AS (
    SELECT 
        o.order_id,
        o.customer_id,
        o.order_purchase_timestamp
    FROM orders AS o
    WHERE o.order_status = 'delivered'
),
payments_per_order AS (
    SELECT
        op.order_id,
        SUM(op.payment_value) AS order_value
    FROM order_payments AS op
    GROUP BY op.order_id
),

/* -----------------------------------------------------------------
   2. Link orders to the customer *unique* id and their order value
-------------------------------------------------------------------*/
customer_orders AS (
    SELECT
        d.order_id,
        c.customer_unique_id,
        d.order_purchase_timestamp,
        COALESCE(p.order_value,0) AS order_value
    FROM delivered_orders AS d
    JOIN customers         AS c ON c.customer_id = d.customer_id
    LEFT JOIN payments_per_order AS p ON p.order_id = d.order_id
),

/* -----------------------------------------------------------------
   3. Aggregate R, F, M metrics for every customer_unique_id
      - Recency: days between the last purchase of the customer and
                 the most recent purchase date present in the data.
      - Frequency: count of delivered orders.
      - Monetary:  total spend across delivered orders.
-------------------------------------------------------------------*/
rfm_raw AS (
    SELECT
        customer_unique_id,
        MAX(order_purchase_timestamp)                                   AS last_purchase,
        CAST(
            julianday( (SELECT MAX(order_purchase_timestamp) 
                        FROM delivered_orders) ) 
          - julianday( MAX(order_purchase_timestamp) )                  AS INTEGER
        )                                                               AS recency_days,
        COUNT(DISTINCT order_id)                                        AS frequency,
        SUM(order_value)                                                AS monetary,
        SUM(order_value) * 1.0 / COUNT(DISTINCT order_id)               AS avg_sales
    FROM customer_orders
    GROUP BY customer_unique_id
),

/* -----------------------------------------------------------------
   4. Create R, F, M scores via quartiles (NTILE(4))
      - R score reversed so that 4 = most recent customers.
-------------------------------------------------------------------*/
rfm_scored AS (
    SELECT
        r.*,
        5 - NTILE(4) OVER (ORDER BY recency_days) AS r_score,   -- 4 = most recent
        NTILE(4)  OVER (ORDER BY frequency)      AS f_score,    -- 4 = most frequent
        NTILE(4)  OVER (ORDER BY monetary)       AS m_score     -- 4 = biggest spenders
    FROM rfm_raw AS r
),

/* -----------------------------------------------------------------
   5. Build the RFM segment label (e.g., 444, 341, …)
-------------------------------------------------------------------*/
rfm_segmented AS (
    SELECT
        customer_unique_id,
        r_score,
        f_score,
        m_score,
        CAST(r_score AS TEXT) || CAST(f_score AS TEXT) || CAST(m_score AS TEXT) 
            AS rfm_segment,
        avg_sales
    FROM rfm_scored
)

/* -----------------------------------------------------------------
   6. Compare average sales across the RFM segments
-------------------------------------------------------------------*/
SELECT
    rfm_segment,
    ROUND(AVG(avg_sales),4)  AS avg_sales_per_customer,
    COUNT(*)                 AS customers_in_segment
FROM rfm_segmented
GROUP BY rfm_segment
ORDER BY rfm_segment;