WITH store_order_counts AS (
    -- 1. Count total orders per store
    SELECT 
        o.store_id,
        s.store_name,
        COUNT(*) AS total_orders
    FROM orders o
    JOIN stores s
        ON s.store_id = o.store_id
    GROUP BY o.store_id
),
max_store AS (
    -- 2. Pick the store with the highest number of orders
    SELECT 
        store_id,
        store_name,
        total_orders
    FROM store_order_counts
    ORDER BY total_orders DESC
    LIMIT 1
)
-- 3. For that store, compute how many of its orders were delivered
SELECT
    m.store_id,
    m.store_name,
    m.total_orders,
    COUNT(d.delivery_id) AS delivered_orders,
    ROUND(1.0 * COUNT(d.delivery_id) / m.total_orders, 4) AS delivered_ratio
FROM orders            o
JOIN max_store         m  ON o.store_id = m.store_id
LEFT JOIN deliveries   d  ON d.delivery_order_id = o.delivery_order_id
                          AND d.delivery_status = 'DELIVERED'
GROUP BY
    m.store_id,
    m.store_name,
    m.total_orders;