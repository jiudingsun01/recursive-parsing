WITH inv AS (      /* inventory lots with their purchase dates                */
    SELECT  i.id          AS inventory_id,
            i.product_id,
            i.qty         AS inv_qty,
            pu.purchased  AS purchased_date
    FROM    inventory  i
    JOIN    purchases  pu
           ON pu.id = i.purchase_id
),
ol AS (       /* every order-line with a quantity that has to be picked       */
    SELECT  id  AS orderline_id,
            product_id,
            qty AS order_qty
    FROM    orderlines
),
ol_inv AS (   /* pair every order-line with all its inventory lots            */
    SELECT  ol.orderline_id,
            ol.product_id,
            ol.order_qty,
            inv.inventory_id,
            inv.inv_qty,
            inv.purchased_date,
            /* cumulative quantity BEFORE current lot (FIFO : purchase date,
               then smallest lot first)                                       */
            SUM(inv.inv_qty) OVER (
                    PARTITION BY ol.orderline_id
                    ORDER BY inv.purchased_date, inv.inv_qty, inv.inventory_id
                    ROWS BETWEEN UNBOUNDED PRECEDING AND 1 PRECEDING
            )                         AS cum_before,
            /* cumulative quantity THROUGH current lot                        */
            SUM(inv.inv_qty) OVER (
                    PARTITION BY ol.orderline_id
                    ORDER BY inv.purchased_date, inv.inv_qty, inv.inventory_id
                    ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW
            )                         AS cum_through
    FROM    ol
    JOIN    inv  ON inv.product_id = ol.product_id
),
alloc AS (    /* quantity actually picked from each lot                       */
    SELECT  orderline_id,
            product_id,
            order_qty,
            inventory_id,
            CASE
                 WHEN COALESCE(cum_before,0) >= order_qty                THEN 0
                 WHEN cum_through              <= order_qty              THEN inv_qty
                 ELSE  order_qty - COALESCE(cum_before,0)
            END AS picked_qty
    FROM    ol_inv
),
per_line AS ( /* total picked per order-line                                  */
    SELECT  ol.orderline_id,
            ol.product_id,
            ol.order_qty,
            SUM(COALESCE(a.picked_qty,0)) AS picked_qty
    FROM    ol  AS ol
    LEFT JOIN alloc AS a
           ON a.orderline_id = ol.orderline_id
    GROUP BY ol.orderline_id, ol.product_id, ol.order_qty
),
per_product AS ( /* pick-percentage per product for every order-line          */
    SELECT  p.name                                                AS product_name,
            (CAST(pl.picked_qty AS REAL) / pl.order_qty) * 100.0  AS pick_pct
    FROM    per_line  pl
    JOIN    products  p ON p.id = pl.product_id
)
SELECT  product_name,
        ROUND(AVG(pick_pct),4) AS avg_pick_percentage
FROM    per_product
GROUP BY product_name
ORDER BY product_name;