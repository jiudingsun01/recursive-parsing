/* ----------------------------------------------------------
   Average pick–percentage per product
   ------------------------------------
   1.  inv        : total stock on hand for every product.
   2.  ord        : every order-line together with the date it was ordered.
   3.  ord_sorted : the same order-lines, but with a running total (FIFO
                    sequence is the order date + order-line id).
   4.  calc       : work-table that also holds the cumulative requirement
                    *before* the current line (prev_cum_req) and the total
                    stock that exists for the product.
   5.  picked     : for every order-line decide how much can actually be
                    picked
                       – full qty  if stock after previous picks is enough
                       – zero      if nothing is left
                       – remainder if only part of the requirement can be
                         covered.
   6.  pick_pct   : percentage picked for the individual order-line.
   7.  Final      : average of those percentages per product name
                    (shown as % with four decimals).
------------------------------------------------------------*/

WITH inv AS (
    SELECT
        product_id,
        SUM(qty)           AS tot_qty              -- total stock on hand
    FROM inventory
    GROUP BY product_id
),
ord AS (
    SELECT
        ol.id              AS orderline_id,
        ol.product_id,
        ol.qty             AS req_qty,
        o.ordered
    FROM orderlines  AS ol
    JOIN orders      AS o   ON o.id = ol.order_id   -- need the order date
),
ord_sorted AS (                                            -- FIFO by date
    SELECT
        orderline_id,
        product_id,
        req_qty,
        ordered,
        SUM(req_qty) OVER (PARTITION BY product_id
                           ORDER BY ordered, orderline_id
                           ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW)
                           AS cum_req_qty                 -- requirement incl. this line
    FROM ord
),
calc AS (
    SELECT
        os.*,
        os.cum_req_qty - os.req_qty   AS prev_cum_req,    -- requirement before this line
        inv.tot_qty
    FROM ord_sorted AS os
    LEFT JOIN inv     ON inv.product_id = os.product_id
),
picked AS (                                                -- what we can pick
    SELECT
        orderline_id,
        product_id,
        req_qty,
        CASE
            WHEN tot_qty IS NULL                 THEN 0
            WHEN tot_qty  >= cum_req_qty         THEN req_qty
            WHEN tot_qty  <= prev_cum_req        THEN 0
            ELSE        tot_qty - prev_cum_req
        END                                   AS picked_qty
    FROM calc
),
pick_pct AS (                                              -- %-per-line
    SELECT
        p.name                          AS product_name,
        CAST(picked_qty AS REAL) / req_qty  AS pct
    FROM picked AS pk
    JOIN products AS p
         ON p.id = pk.product_id
    WHERE req_qty > 0
)
SELECT
    product_name,
    ROUND(AVG(pct) * 100.0, 4) AS average_pick_percentage
FROM pick_pct
GROUP BY product_name
ORDER BY product_name;