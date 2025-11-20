WITH total_per_store AS (
    -- 1. Count total orders per store
    SELECT 
        o.store_id,
        s.store_name,
        COUNT(*) AS total_orders
    FROM orders AS o
    JOIN stores AS s
      ON o.store_id = s.store_id
    GROUP BY o.store_id
),
top_store AS (
    -- 2. Select the store with the highest number of orders
    SELECT 
        store_id,
        store_name,
        total_orders
    FROM total_per_store
    ORDER BY total_orders DESC
    LIMIT 1
),
delivered_counts AS (
    -- 3. Count how many of that store’s orders appear in deliveries
    --    with status = 'DELIVERED'
    SELECT
        ts.store_id,
        COUNT(DISTINCT o.order_id) AS delivered_orders
    FROM top_store AS ts
    JOIN orders AS o
      ON o.store_id = ts.store_id
    JOIN deliveries AS d
      ON d.delivery_order_id = o.delivery_order_id
    WHERE d.delivery_status = 'DELIVERED'
    GROUP BY ts.store_id
)
-- 4. Final output with ratio of delivered orders to total orders
SELECT
    ts.store_name,
    ts.total_orders,
    COALESCE(dc.delivered_orders, 0) AS delivered_orders,
    ROUND(CAST(COALESCE(dc.delivered_orders, 0) AS FLOAT) / ts.total_orders, 4) AS delivered_to_total_ratio
FROM top_store AS ts
LEFT JOIN delivered_counts AS dc
  ON ts.store_id = dc.store_id;