WITH delivered_orders AS (
    -- 1. keep only delivered orders
    SELECT
        o.order_id,
        o.customer_id,
        o.order_purchase_timestamp
    FROM orders AS o
    WHERE o.order_status = 'delivered'
),
order_payments_sum AS (
    -- 2. total paid per order
    SELECT
        op.order_id,
        SUM(op.payment_value) AS order_value
    FROM order_payments AS op
    GROUP BY op.order_id
),
order_values AS (
    -- 3. join the delivered orders with their payment totals
    SELECT
        d.order_id,
        d.customer_id,
        d.order_purchase_timestamp,
        ops.order_value
    FROM delivered_orders AS d
    JOIN order_payments_sum AS ops
          ON ops.order_id = d.order_id
),
customer_metrics AS (
    -- 4. R, F, M data for every customer_unique_id
    SELECT
        c.customer_unique_id,
        MAX(ov.order_purchase_timestamp)              AS last_purchase,
        COUNT(DISTINCT ov.order_id)                   AS frequency,
        SUM(ov.order_value)                           AS monetary
    FROM order_values  AS ov
    JOIN customers     AS c
          ON c.customer_id = ov.customer_id
    GROUP BY c.customer_unique_id
),
reference_date AS (
    -- 5. global most-recent purchase date (needed for recency)
    SELECT MAX(last_purchase) AS max_purchase_date
    FROM   customer_metrics
),
customer_rfm AS (
    -- 6. complete RFM metrics + average sale per order
    SELECT
        cm.customer_unique_id,
        CAST( julianday(ref.max_purchase_date)
              - julianday(cm.last_purchase) AS INTEGER)      AS recency_days,
        cm.frequency,
        cm.monetary,
        cm.monetary * 1.0 / cm.frequency                      AS avg_sales
    FROM customer_metrics AS cm
    CROSS JOIN reference_date AS ref
),
scored AS (
    -- 7. quartile-based RFM scoring
    SELECT
        customer_unique_id,
        recency_days,
        frequency,
        monetary,
        avg_sales,
        5 - NTILE(4) OVER (ORDER BY recency_days ASC)  AS recency_score,   -- most recent ⇒ 4
        NTILE(4) OVER (ORDER BY frequency DESC)        AS frequency_score, -- most frequent ⇒ 4
        NTILE(4) OVER (ORDER BY monetary  DESC)        AS monetary_score   -- highest spend ⇒ 4
    FROM customer_rfm
),
customer_segment AS (
    -- 8. build the RFM segment label (e.g. 443, 214 …)
    SELECT
        customer_unique_id,
        recency_score,
        frequency_score,
        monetary_score,
        (recency_score || frequency_score || monetary_score) AS rfm_segment,
        avg_sales
    FROM scored
)
-- 9. average sales per order across customers inside each RFM segment
SELECT
    rfm_segment,
    ROUND(AVG(avg_sales), 4)  AS avg_sales_per_order,
    COUNT(*)                  AS customers_in_segment
FROM customer_segment
GROUP BY rfm_segment
ORDER BY rfm_segment;