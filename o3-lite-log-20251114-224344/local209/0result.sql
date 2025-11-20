WITH store_order_counts AS (
    -- total number of orders per store
    SELECT 
        o."store_id",
        s."store_name",
        COUNT(*) AS total_orders
    FROM "orders" o
    JOIN "stores" s ON s."store_id" = o."store_id"
    GROUP BY o."store_id"
),
top_store AS (
    -- the store with the highest number of orders
    SELECT 
        soc."store_id",
        soc."store_name",
        soc.total_orders
    FROM store_order_counts soc
    ORDER BY soc.total_orders DESC
    LIMIT 1
),
delivered_counts AS (
    -- how many of that store's orders were delivered
    SELECT 
        o."store_id",
        COUNT(*) AS delivered_orders
    FROM "orders" o
    JOIN "deliveries" d 
        ON d."delivery_order_id" = o."delivery_order_id"
       AND d."delivery_status" = 'DELIVERED'
    GROUP BY o."store_id"
)
SELECT
    ts."store_name",
    ROUND(
        1.0 * COALESCE(dc.delivered_orders, 0) / ts.total_orders,
        4
    ) AS delivered_to_total_ratio
FROM top_store ts
LEFT JOIN delivered_counts dc
       ON dc."store_id" = ts."store_id";