WITH store_counts AS (
    -- 1. Count total orders for each store
    SELECT 
        store_id,
        COUNT(*) AS total_orders
    FROM orders
    GROUP BY store_id
),
top_store AS (
    -- 2. Pick the store with the highest number of orders
    SELECT 
        store_id,
        total_orders
    FROM store_counts
    ORDER BY total_orders DESC, store_id
    LIMIT 1
)
-- 3. For that store, compute how many of its orders were actually delivered
SELECT
    st.store_name,
    ts.total_orders,
    SUM(CASE WHEN d.delivery_status = 'DELIVERED' THEN 1 ELSE 0 END)              AS delivered_orders,
    ROUND(1.0 * SUM(CASE WHEN d.delivery_status = 'DELIVERED' THEN 1 ELSE 0 END)
          / ts.total_orders, 4)                                                   AS delivered_to_total_ratio
FROM top_store          ts
JOIN stores              st ON st.store_id = ts.store_id
JOIN orders              o  ON o.store_id = ts.store_id
LEFT JOIN deliveries     d  ON d.delivery_order_id = o.delivery_order_id
GROUP BY st.store_name, ts.total_orders;