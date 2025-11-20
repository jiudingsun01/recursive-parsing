WITH orders_per_store AS (
    SELECT
        o.store_id,
        COUNT(*) AS total_orders
    FROM orders o
    GROUP BY o.store_id
),
top_store AS (
    SELECT
        ops.store_id,
        ops.total_orders
    FROM orders_per_store ops
    ORDER BY ops.total_orders DESC
    LIMIT 1
),
delivered_counts AS (
    SELECT
        o.store_id,
        COUNT(*) AS delivered_orders
    FROM orders o
    JOIN deliveries d
      ON o.delivery_order_id = d.delivery_order_id
     AND d.delivery_status = 'DELIVERED'
    WHERE o.store_id = (SELECT store_id FROM top_store)
    GROUP BY o.store_id
)
SELECT
    s.store_name,
    ts.total_orders,
    COALESCE(dc.delivered_orders, 0) AS delivered_orders,
    ROUND(
        CAST(COALESCE(dc.delivered_orders, 0) AS REAL) / ts.total_orders,
        4
    ) AS delivered_to_total_ratio
FROM top_store ts
JOIN stores s ON s.store_id = ts.store_id
LEFT JOIN delivered_counts dc ON dc.store_id = ts.store_id;