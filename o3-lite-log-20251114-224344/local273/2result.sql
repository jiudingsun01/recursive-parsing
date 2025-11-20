WITH
/* 1.  Orders that have to be picked (one row per order-line)             */
product_orders AS (
    SELECT  ol.id            AS orderline_id,
            ol.product_id,
            o.ordered        AS order_date,
            ol.qty           AS order_qty
    FROM    orderlines  AS ol
    JOIN    orders      AS o  ON o.id = ol.order_id
),

/* 2.  Sequence the order-lines per product chronologically (FIFO)        */
ordered_lines AS (
    SELECT  po.*,
            ROW_NUMBER() OVER (
                PARTITION BY product_id
                ORDER BY date(order_date), orderline_id
            )                                                             AS rn,
            SUM(order_qty) OVER (
                PARTITION BY product_id
                ORDER BY date(order_date), orderline_id
                ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW
            )                                                             AS cum_demand
    FROM    product_orders  AS po
),

/* 3.  How much inventory is on hand for every product                    */
product_inventory AS (
    SELECT  product_id,
            SUM(qty)  AS total_inventory
    FROM    inventory
    GROUP BY product_id
),

/* 4.  Allocate inventory to every order-line (FIFO) and                   */
/*     work out how much can actually be picked from the overlapping      */
/*     quantity that is still on hand at that moment                      */
alloc AS (
    SELECT  ol.orderline_id,
            ol.product_id,
            ol.order_qty,
            COALESCE(pi.total_inventory,0)                                AS total_inventory,
            ol.cum_demand,
            CASE
                 /* nothing left before this order-line gets serviced     */
                 WHEN COALESCE(pi.total_inventory,0) <= ol.cum_demand - ol.order_qty
                      THEN 0
                 /* enough stock to fulfil the whole line                 */
                 WHEN COALESCE(pi.total_inventory,0) >= ol.cum_demand
                      THEN ol.order_qty
                 /* partly fulfilled – whatever is still available        */
                 ELSE COALESCE(pi.total_inventory,0) - (ol.cum_demand - ol.order_qty)
            END                                                           AS picked_qty
    FROM    ordered_lines     AS ol
    LEFT JOIN product_inventory AS pi USING (product_id)
)

/* 5.  Average pick-percentage per product                                */
SELECT  p.name                                                    AS product_name,
        ROUND( AVG(1.0 * picked_qty / order_qty), 4 )             AS avg_pick_percentage
FROM    alloc      AS a
JOIN    products   AS p  ON p.id = a.product_id
GROUP BY p.name
ORDER BY p.name;