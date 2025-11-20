WITH picked AS (
    /* quantity actually picked for every order–product pair
       (sum of all pick-lines that belong to that order and product)          */
    SELECT 
        ol.id                     AS orderline_id,
        ol.product_id,
        ol.qty                    AS ordered_qty,
        COALESCE(SUM(pl.qty),0)   AS picked_qty
    FROM orderlines      AS ol
    JOIN orders          AS o   ON o.id          = ol.order_id          -- order header
    LEFT JOIN picking_line AS pl
           ON pl.order_id  = ol.order_id
          AND pl.product_id = ol.product_id     -- the lines that were really picked
    GROUP BY ol.id
),
percent_per_line AS (
    /* pick-percentage for each individual order line
       (picked only counts the overlapping part with the ordered quantity)   */
    SELECT
        p.id            AS product_id,
        CASE 
            WHEN ordered_qty = 0 THEN 0.0
            ELSE ROUND(1.0 * MIN(picked_qty,ordered_qty) / ordered_qty, 4)
        END             AS pick_pct
    FROM picked
    JOIN products p ON p.id = picked.product_id
)
SELECT
    p.name                                  AS product_name,
    ROUND(AVG(pl.pick_pct)*100, 4)          AS avg_pick_percentage
FROM percent_per_line  AS pl
JOIN products          AS p ON p.id = pl.product_id
GROUP BY p.name
ORDER BY p.name;