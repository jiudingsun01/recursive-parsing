SELECT
    p.id   AS product_id,
    p.name AS product_name,
    ROUND(AVG(pl.qty), 4) AS avg_units_picked
FROM picking_line AS pl
JOIN products     AS p  ON p.id = pl.product_id
WHERE pl.order_id = 421                     -- picked for order 421
GROUP BY p.id, p.name                       -- one row per product
ORDER BY p.id;                              -- (FIFO order preserved by id)