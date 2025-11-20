WITH inv_fifo AS (
    /* FIFO ranking of inventory rows – earliest purchase first,
       and for equal dates pick the row with the smallest quantity */
    SELECT  i.location_id,
            i.product_id,
            i.qty                             AS inventory_qty,
            pu.purchased                      AS purchased_date,
            ROW_NUMBER() OVER (
                PARTITION BY i.location_id, i.product_id
                ORDER BY pu.purchased, i.qty
            )                                 AS rn
    FROM    inventory  i
    JOIN    purchases  pu   ON pu.id = i.purchase_id
),
/* Match every picking-line to the first FIFO inventory row
   at the same location & product, and calculate how much
   of the request can actually be picked (overlap).        */
pick_match AS (
    SELECT  pl.order_id,
            pl.product_id,
            pl.qty                         AS pick_requested,
            COALESCE(f.inventory_qty, 0)   AS inventory_qty,
            CASE
                 WHEN COALESCE(f.inventory_qty, 0) >= pl.qty
                 THEN pl.qty
                 ELSE COALESCE(f.inventory_qty, 0)
            END                           AS picked_qty
    FROM    picking_line pl
    LEFT JOIN inv_fifo   f
           ON f.location_id = pl.location_id
          AND f.product_id = pl.product_id
          AND f.rn         = 1          -- FIFO choice
),
/* Total quantity ordered per order & product              */
order_qty AS (
    SELECT  ol.order_id,
            ol.product_id,
            SUM(ol.qty) AS order_qty
    FROM    orderlines ol
    GROUP BY ol.order_id, ol.product_id
),
/* Pick percentage per individual order & product          */
order_pick_pct AS (
    SELECT  oq.order_id,
            oq.product_id,
            oq.order_qty,
            COALESCE(pm_sum.picked_qty, 0)            AS picked_qty,
            CASE 
                 WHEN oq.order_qty = 0
                 THEN 0
                 ELSE 1.0 * COALESCE(pm_sum.picked_qty, 0) 
                      / oq.order_qty
            END                                       AS pick_pct
    FROM    order_qty oq
    LEFT JOIN (
        SELECT  order_id,
                product_id,
                SUM(picked_qty) AS picked_qty
        FROM    pick_match
        GROUP BY order_id, product_id
    ) pm_sum
           ON pm_sum.order_id   = oq.order_id
          AND pm_sum.product_id = oq.product_id
)
/* Average pick percentage per product name                */
SELECT      pr.name                                   AS product_name,
            ROUND(AVG(pick_pct) * 100.0, 4)           AS avg_pick_percentage
FROM        order_pick_pct opp
JOIN        products pr ON pr.id = opp.product_id
GROUP BY    pr.name
ORDER BY    pr.name;