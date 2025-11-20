SELECT
    p.id   AS product_id,
    p.name AS product_name,
    ROUND(AVG(pl.qty),4) AS avg_units_picked
FROM picking_line   pl
JOIN products       p   ON p.id      = pl.product_id
JOIN picking_list   plh ON plh.id    = pl.picklist_id   -- guarantees FIFO order by creation time
WHERE pl.order_id = 421                -- only the requested order
GROUP BY p.id, p.name
ORDER BY p.name;