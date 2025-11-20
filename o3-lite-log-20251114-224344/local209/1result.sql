WITH store_order_counts AS (          -- 1. total orders per store
    SELECT 
        o.store_id,
        COUNT(*) AS total_orders
    FROM orders o
    GROUP BY o.store_id
),
top_store AS (                        -- 2. store with the highest number of orders
    SELECT 
        store_id,
        total_orders
    FROM store_order_counts
    ORDER BY total_orders DESC
    LIMIT 1
),
delivered_counts AS (                 -- 3. delivered orders for every store
    SELECT 
        o.store_id,
        COUNT(*) AS delivered_orders
    FROM orders      o
    JOIN deliveries  d 
          ON d.delivery_order_id = o.delivery_order_id
         AND d.delivery_status = 'DELIVERED'
    GROUP BY o.store_id
)
-- 4. final answer: top store, its totals, and the ratio
SELECT
    s.store_name,
    ts.total_orders,
    COALESCE(dc.delivered_orders, 0) AS delivered_orders,
    ROUND(1.0 * COALESCE(dc.delivered_orders, 0) / ts.total_orders, 4) AS delivered_to_total_ratio
FROM   top_store ts
LEFT JOIN stores           s  ON s.store_id = ts.store_id
LEFT JOIN delivered_counts dc ON dc.store_id = ts.store_id;