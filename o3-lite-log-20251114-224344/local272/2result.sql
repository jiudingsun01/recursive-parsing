WITH order_products AS (          -- 1. quantity that has to be picked for order 423
    SELECT  ol.product_id,
            SUM(ol.qty)  AS total_qty
    FROM    orderlines  AS ol
    WHERE   ol.order_id = 423
    GROUP BY ol.product_id
),
inv AS (                           -- 2. stock in warehouse-1 for those products
    SELECT  i.id          AS inventory_id,
            i.product_id,
            i.qty         AS inv_qty,
            pu.purchased,                 -- purchase date = FIFO priority
            l.aisle,
            l.position
    FROM    inventory  AS i
    JOIN    locations  AS l   ON l.id = i.location_id
    JOIN    purchases  AS pu  ON pu.id = i.purchase_id
    WHERE   l.warehouse = 1
      AND   i.product_id IN (SELECT product_id FROM order_products)
),
inv_ranked AS (                    -- 3. running stock per product ordered by rule:
                                   --    earliest purchase, then smaller lot size
    SELECT  inv.*,
            op.total_qty,
            SUM(inv.inv_qty) OVER (
                  PARTITION BY inv.product_id
                  ORDER BY inv.purchased, inv.inv_qty, inv.inventory_id
            ) - inv.inv_qty              AS cum_before,     -- stock before this row
            SUM(inv.inv_qty) OVER (
                  PARTITION BY inv.product_id
                  ORDER BY inv.purchased, inv.inv_qty, inv.inventory_id
            )                            AS cum_after       -- stock incl. this row
    FROM    inv
    JOIN    order_products AS op USING (product_id)
),
alloc AS (                         -- 4. decide how much to pick from each location
    SELECT  product_id,
            aisle,
            position,
            CASE
                WHEN cum_before >= total_qty     THEN 0                 -- already filled
                WHEN cum_after  <= total_qty     THEN inv_qty           -- take it all
                ELSE total_qty - cum_before                              -- take remainder
            END AS pick_qty
    FROM    inv_ranked
)
SELECT  product_id,
        aisle,
        position,
        pick_qty
FROM    alloc
WHERE   pick_qty > 0                       -- only the needed pick rows
ORDER BY product_id,
         aisle,
         position;