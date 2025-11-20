WITH picked AS (
    /* 1.  Identify all real pick-registrations (“P” = Pick)
           that belong to pick-lists containing order 421        */
    SELECT  pl.product_id,
            pl.qty
    FROM    picking_log   AS lg
    JOIN    picking_line  AS pl
           ON  pl.picklist_id = lg.picklist_id
           AND pl.line_no    = lg.pickline_no
    WHERE   lg.activity = 'P'
      AND   pl.order_id = 421
)
SELECT  pr.id   AS product_id,
        pr.name AS product_name,
        ROUND(AVG(picked.qty),4) AS avg_units_picked
FROM    picked
JOIN    products AS pr
      ON pr.id = picked.product_id
GROUP BY pr.id, pr.name
ORDER BY pr.id;