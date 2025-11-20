WITH delivered_orders AS (
    /* delivered orders tied to the unique customer id */
    SELECT 
        o.order_id,
        c.customer_unique_id,
        datetime(o.order_purchase_timestamp)       AS order_purchase_timestamp
    FROM orders               AS o
    JOIN customers            AS c  ON o.customer_id = c.customer_id
    WHERE o.order_status = 'delivered'
),
payments_per_order AS (
    /* total amount actually paid per order */
    SELECT 
        op.order_id,
        SUM(op.payment_value)                      AS payment_value
    FROM order_payments        AS op
    GROUP BY op.order_id
),
order_sales AS (
    /* each delivered order with its payment value */
    SELECT 
        d.customer_unique_id,
        d.order_id,
        d.order_purchase_timestamp,
        COALESCE(p.payment_value,0)                AS payment_value
    FROM delivered_orders      AS d
    LEFT JOIN payments_per_order AS p ON p.order_id = d.order_id
),
rfm_base AS (
    /* raw R, F, M values per customer */
    SELECT 
        customer_unique_id,
        MAX(order_purchase_timestamp)              AS last_purchase_date,
        COUNT(order_id)                            AS frequency,
        SUM(payment_value)                         AS monetary
    FROM order_sales
    GROUP BY customer_unique_id
),
recency_calc AS (
    /* recency (in days) = difference between global most recent purchase and customer’s last purchase */
    SELECT 
        rb.*,
        CAST(
            (JULIANDAY( (SELECT MAX(order_purchase_timestamp) FROM order_sales) )
             - JULIANDAY(last_purchase_date)
            ) AS INTEGER)                          AS recency_days
    FROM rfm_base rb
),
scored AS (
    /* Quartile-based scoring: 1 (worst) … 4 (best); 
       for Recency we reverse the ranking so that more recent = higher score */
    SELECT
        customer_unique_id,
        recency_days,
        frequency,
        monetary,
        5 - NTILE(4) OVER (ORDER BY recency_days ASC)  AS r_score,   -- lower recency → higher score
        NTILE(4) OVER (ORDER BY frequency DESC)         AS f_score,   -- more orders  → higher score
        NTILE(4) OVER (ORDER BY monetary DESC)          AS m_score    -- more spend   → higher score
    FROM recency_calc
),
customer_avg_sales AS (
    /* average sale per order for every customer */
    SELECT
        customer_unique_id,
        r_score,
        f_score,
        m_score,
        monetary,
        frequency,
        monetary * 1.0 / frequency                     AS avg_sale_per_order
    FROM scored
)
SELECT
    printf('%d%d%d', r_score, f_score, m_score)        AS rfm_segment,
    COUNT(*)                                           AS customers_in_segment,
    ROUND(AVG(avg_sale_per_order), 4)                  AS average_sale_per_order
FROM customer_avg_sales
GROUP BY rfm_segment
ORDER BY rfm_segment;