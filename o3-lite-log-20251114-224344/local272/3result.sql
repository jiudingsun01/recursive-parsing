WITH
/*----------------------------------------------------
1) Order-lines for order 423 (in original entry order)
----------------------------------------------------*/
order_ln AS (
    SELECT  ol.id  AS orderline_id,
            ol.product_id,
            ol.qty,
            /* cumulative demand INCLUDING this line                              */
            SUM(ol.qty) OVER (PARTITION BY ol.product_id ORDER BY ol.id)
                                   AS cum_need,
            /* cumulative demand BEFORE this line (NULL→0)                        */
            COALESCE(
                SUM(ol.qty) OVER (PARTITION BY ol.product_id ORDER BY ol.id
                                  ROWS BETWEEN UNBOUNDED PRECEDING AND 1 PRECEDING)
            ,0)                               AS cum_need_prev
    FROM    orderlines AS ol
    WHERE   ol.order_id = 423
),
/*----------------------------------------------------
2) Inventory in warehouse 1, prioritised by:
      a) earliest purchase date
      b) smaller quantity
      c) inventory id (tie-breaker)
----------------------------------------------------*/
stock AS (
    SELECT  i.id              AS inv_id,
            i.product_id,
            i.qty             AS inv_qty,
            COALESCE(p.purchased,'9999-12-31') AS purchased_dt,
            l.aisle,
            l.position,
            /* cumulative stock INCLUDING this row                                */
            SUM(i.qty) OVER (PARTITION BY i.product_id
                             ORDER BY COALESCE(p.purchased,'9999-12-31'),
                                      i.qty,
                                      i.id)                  AS cum_inv,
            /* cumulative stock BEFORE this row (NULL→0)                           */
            COALESCE(
                SUM(i.qty) OVER (PARTITION BY i.product_id
                                 ORDER BY COALESCE(p.purchased,'9999-12-31'),
                                          i.qty,
                                          i.id
                                 ROWS BETWEEN UNBOUNDED PRECEDING AND 1 PRECEDING)
            ,0)                              AS cum_inv_prev
    FROM    inventory  AS i
    JOIN    locations  AS l  ON l.id = i.location_id
    LEFT JOIN purchases AS p ON p.id = i.purchase_id
    WHERE   l.warehouse = 1
      AND   i.product_id IN (SELECT DISTINCT product_id FROM order_ln)
      AND   i.qty > 0
),
/*----------------------------------------------------
3) Calculate the quantity to pick from each stock row
   for every order-line (overlap between demand & supply
   “ranges” on the cumulative axes).
----------------------------------------------------*/
picks AS (
    SELECT  ol.orderline_id,
            ol.product_id,
            st.aisle,
            st.position,
            CASE
                WHEN ol.cum_need_prev >= st.cum_inv       THEN 0
                WHEN ol.cum_need      <= st.cum_inv_prev  THEN 0
                ELSE  MIN(ol.cum_need,  st.cum_inv)
                   -  MAX(ol.cum_need_prev, st.cum_inv_prev)
            END  AS pick_qty
    FROM    order_ln AS ol
    JOIN    stock    AS st  ON st.product_id = ol.product_id
)
/*----------------------------------------------------
4) Final result – only the locations that are picked
----------------------------------------------------*/
SELECT  orderline_id,
        product_id,
        aisle,
        position,
        ROUND(pick_qty,4) AS pick_qty
FROM    picks
WHERE   pick_qty > 0
ORDER BY orderline_id,
         product_id,
         aisle,
         position;