WITH order_demand AS (          -- how much of every product each order needs
    SELECT 
        ol."order_id",
        ol."product_id",
        SUM(ol."qty")       AS ordered_qty
    FROM "orderlines" ol
    GROUP BY ol."order_id", ol."product_id"
),
picked_totals AS (             -- how much was actually picked for every order / product
    SELECT
        pl."order_id",
        pl."product_id",
        SUM(pl."qty")       AS picked_qty
    FROM "picking_line" pl
    GROUP BY pl."order_id", pl."product_id"
),
order_fulfilment AS (          -- effective picked quantity (cannot exceed what was ordered)
    SELECT
        d."product_id",
        d.ordered_qty,
        CASE
            WHEN p.picked_qty IS NULL       THEN 0.0
            WHEN p.picked_qty > d.ordered_qty THEN d.ordered_qty
            ELSE p.picked_qty
        END                                AS eff_picked_qty
    FROM order_demand d
    LEFT JOIN picked_totals p
           ON p."order_id"   = d."order_id"
          AND p."product_id" = d."product_id"
)
SELECT
    pr."name"                                           AS product_name,
    ROUND(AVG(eff_picked_qty * 1.0 / ordered_qty), 4)   AS avg_pick_percentage
FROM order_fulfilment f
JOIN "products"  pr ON pr."id" = f."product_id"
GROUP BY pr."name"
ORDER BY pr."name";