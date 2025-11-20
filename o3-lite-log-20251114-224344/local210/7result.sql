WITH finished_per_month AS (
    SELECT
        s."hub_id",
        o."order_created_year"      AS year,
        SUM(CASE WHEN o."order_created_month" = 2 THEN 1 ELSE 0 END) AS feb_orders,
        SUM(CASE WHEN o."order_created_month" = 3 THEN 1 ELSE 0 END) AS mar_orders
    FROM "orders"  o
    JOIN "stores"  s ON s."store_id" = o."store_id"
    WHERE o."order_status" = 'FINISHED'
    GROUP BY
        s."hub_id",
        o."order_created_year"
),
growth AS (
    SELECT
        f.*,
        (CAST(f."mar_orders" - f."feb_orders" AS FLOAT) / f."feb_orders") * 100.0 AS pct_increase
    FROM finished_per_month f
    WHERE f."feb_orders" > 0          -- avoid division by zero
      AND f."mar_orders" > f."feb_orders"
)
SELECT
    h."hub_id",
    h."hub_name",
    h."hub_city",
    h."hub_state",
    g."year",
    g."feb_orders",
    g."mar_orders",
    ROUND(g."pct_increase", 4) AS percent_increase
FROM growth g
JOIN "hubs" h
  ON h."hub_id" = g."hub_id"
WHERE g."pct_increase" > 20          -- more than 20% increase
ORDER BY
    h."hub_id",
    g."year";