WITH store_orders AS (
    SELECT
        o.store_id,
        s.store_name,
        COUNT(*)                                                AS total_orders,
        SUM(
            CASE 
                WHEN d.delivery_order_id IS NOT NULL 
                     AND d.delivery_status = 'DELIVERED'
                THEN 1 ELSE 0 
            END
        )                                                       AS delivered_orders
    FROM orders o
    JOIN stores      s ON s.store_id      = o.store_id
    LEFT JOIN deliveries d 
              ON d.delivery_order_id = o.delivery_order_id
             AND d.delivery_status   = 'DELIVERED'
    GROUP BY o.store_id, s.store_name
),
top_store AS (
    SELECT *
    FROM store_orders
    ORDER BY total_orders DESC
    LIMIT 1
)
SELECT
    store_name,
    total_orders,
    delivered_orders,
    CAST(delivered_orders AS FLOAT) / total_orders AS delivered_ratio
FROM top_store;