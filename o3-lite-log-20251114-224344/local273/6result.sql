WITH picked AS (
    /* 1.  For every order-line work out how many units were really picked.
           If several picking-lines serve the same order-line we total them,
           but we never count more than the quantity that was ordered          */
    SELECT
        ol.product_id,
        ol.id                    AS orderline_id,
        ol.qty                   AS ordered_qty,
        CASE 
            WHEN COALESCE(SUM(pl.qty),0) > ol.qty 
                 THEN ol.qty                      -- cap to ordered qty
            ELSE COALESCE(SUM(pl.qty),0)
        END                        AS picked_qty
    FROM   orderlines  AS ol
    LEFT JOIN picking_line AS pl
           ON  pl.order_id  = ol.order_id
           AND pl.product_id = ol.product_id
    GROUP  BY ol.id
),
pick_pct AS (
    /* 2.  Convert the picked amount to a pick-percentage per order-line       */
    SELECT
        product_id,
        CAST(picked_qty AS REAL) / ordered_qty AS pick_pct
    FROM   picked
    WHERE  ordered_qty > 0
)
 /* 3.  Average the pick-percentage per product and list alphabetically       */
SELECT
    p.name                                   AS product_name,
    ROUND(AVG(pick_pct), 4)                  AS avg_pick_percentage
FROM   pick_pct pp
JOIN   products p
       ON p.id = pp.product_id
GROUP  BY p.name
ORDER  BY p.name;