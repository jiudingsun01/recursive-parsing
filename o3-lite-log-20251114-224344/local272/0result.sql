WITH
/* 1. All order-lines for the required order – keep the original
       order-line sequence so the cumulative demand follows the
       same sequence when a product appears several times            */
order_lines AS (
    SELECT  ol.id          AS orderline_id,
            ol.product_id,
            ol.qty         AS line_qty
    FROM    orderlines AS ol
    WHERE   ol.order_id = 423
),
/* 2. Total quantity that must be picked per product                */
order_demand AS (
    SELECT  product_id,
            SUM(line_qty) AS total_qty
    FROM    order_lines
    GROUP BY product_id
),
/* 3. Inventory that can be used (only warehouse 1) together with
       purchase date so we can prioritise “oldest first” and then
       by the smallest on-hand quantity                             */
ranked_inventory AS (
    SELECT  i.id                    AS inventory_id,
            i.product_id,
            i.qty                   AS inv_qty,
            p.purchased,                    -- purchase date
            l.aisle,
            l.position,
            /* priority: oldest purchase, then smallest qty,
               finally inventory id for a stable order              */
            ROW_NUMBER() OVER (
                 PARTITION BY i.product_id
                 ORDER BY p.purchased, i.qty, i.id
            )                       AS rn,
            /* running total inside each product so that we can
               see when the overall demand has been fulfilled       */
            SUM(i.qty) OVER (
                 PARTITION BY i.product_id
                 ORDER BY p.purchased, i.qty, i.id
            )                       AS cum_inv_qty
    FROM    inventory  AS i
    JOIN    locations  AS l ON l.id = i.location_id
    JOIN    purchases  AS p ON p.id = i.purchase_id
    WHERE   l.warehouse = 1
      AND   i.qty > 0
      AND   i.product_id IN (SELECT DISTINCT product_id
                             FROM order_lines)
),
/* 4. Decide how much to take from every inventory row so the
       grand total exactly equals the demand but never exceeds the
       stock on any single location                                 */
to_pick AS (
    SELECT  r.product_id,
            r.aisle,
            r.position,
            CASE
                 /* demand was already satisfied before this row    */
                 WHEN LAG(r.cum_inv_qty,1,0)
                        OVER (PARTITION BY r.product_id
                              ORDER BY r.rn) >= d.total_qty
                 THEN 0
                 /* demand is fulfilled part-way through this row   */
                 WHEN r.cum_inv_qty > d.total_qty
                 THEN d.total_qty
                      - LAG(r.cum_inv_qty,1,0)
                        OVER (PARTITION BY r.product_id
                              ORDER BY r.rn)
                 /* take everything from this row                   */
                 ELSE r.inv_qty
            END                 AS qty_to_pick
    FROM    ranked_inventory AS r
    JOIN    order_demand     AS d
           ON d.product_id = r.product_id
),
/* 5. Only keep the rows where something actually has to be picked  */
final AS (
    SELECT  product_id,
            aisle,
            position,
            qty_to_pick
    FROM    to_pick
    WHERE   qty_to_pick > 0
)
SELECT  product_id,
        aisle,
        position,
        qty_to_pick
FROM    final
ORDER BY product_id,
         aisle,
         position;