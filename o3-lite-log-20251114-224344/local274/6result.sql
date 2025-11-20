/* products picked for order 421 and the average quantity (units) taken per pick-line
   The picking_line table already lists the individual (FIFO–created) pick-lines for
   each product/location.  By grouping these lines per product we get the average
   number of units that were actually picked (FIFO) for every product on the order. */
WITH picks AS (
    SELECT
        pl.product_id,
        p.name        AS product_name,
        pl.qty
    FROM picking_line AS pl
    JOIN products    AS p  ON p.id = pl.product_id
    WHERE pl.order_id = 421                -- only the required order
)
SELECT
    product_id,
    product_name,
    ROUND(AVG(qty),4) AS avg_units_picked   -- average units per FIFO pick-line
FROM picks
GROUP BY product_id, product_name
ORDER BY product_id;