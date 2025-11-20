SELECT
    pr."name"                                   AS product_name,
    ROUND(AVG(pl."qty"),4)                      AS avg_units_picked
FROM   "picking_line"  AS pl
JOIN   "products"      AS pr ON pr."id" = pl."product_id"
WHERE  pl."order_id" = 421                     -- only the required order
GROUP  BY pr."id", pr."name"                   -- one row per product
ORDER  BY pr."name";