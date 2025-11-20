WITH
/* 1. Order-lines for order 423 together with running (cumulative) demand
      – the running totals are calculated per product in the
        sequence of the order-line IDs                        */
order_req AS (
    SELECT
        ol.id                         AS orderline_id,
        ol.product_id,
        ol.qty                        AS ordered_qty,
        /* cumulative demand up to and incl. this order-line */
        SUM(ol.qty) OVER (
            PARTITION BY ol.product_id
            ORDER BY ol.id
            ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW
        )                              AS cum_ord_qty,
        /* cumulative demand before this order-line          */
        SUM(ol.qty) OVER (
            PARTITION BY ol.product_id
            ORDER BY ol.id
            ROWS BETWEEN UNBOUNDED PRECEDING AND 1 PRECEDING
        )                              AS prev_cum_ord_qty
    FROM orderlines ol
    WHERE ol.order_id = 423
),

/* 2. Inventory that is stored in warehouse 1
      – ordered by earliest purchase date first and, within the same
        date, by smaller on-hand quantity                       */
inv_stock AS (
    SELECT
        inv.id                       AS inv_id,
        inv.product_id,
        inv.qty                      AS inv_qty,
        loc.aisle,
        loc.position,
        pur.purchased,
        /* running totals of inventory (FIFO & small-qty first) */
        SUM(inv.qty) OVER (
            PARTITION BY inv.product_id
            ORDER BY pur.purchased, inv.qty, inv.id
            ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW
        )                             AS cum_inv_qty,
        SUM(inv.qty) OVER (
            PARTITION BY inv.product_id
            ORDER BY pur.purchased, inv.qty, inv.id
            ROWS BETWEEN UNBOUNDED PRECEDING AND 1 PRECEDING
        )                             AS prev_cum_inv_qty
    FROM inventory  inv
    JOIN locations  loc ON loc.id = inv.location_id
                       AND loc.warehouse = 1            -- only warehouse 1
    JOIN purchases  pur ON pur.id = inv.purchase_id
),

/* 3. Allocate inventory to each order-line.
      A location contributes if its cumulative stock interval overlaps
      the outstanding demand interval of the (running) order-line.     */
alloc AS (
    SELECT
        o.orderline_id,
        o.product_id,
        i.aisle,
        i.position,
        /* quantity to pick from this location = overlap of intervals
           (prev_cum_inv_qty ,  cum_inv_qty]  ∩  (prev_cum_ord_qty , cum_ord_qty] */
        (CASE
             WHEN i.cum_inv_qty < o.cum_ord_qty THEN i.cum_inv_qty
             ELSE o.cum_ord_qty
         END)
       - COALESCE(
             CASE
                 WHEN i.prev_cum_inv_qty > COALESCE(o.prev_cum_ord_qty,0)
                      THEN i.prev_cum_inv_qty
                 ELSE COALESCE(o.prev_cum_ord_qty,0)
             END ,0)                    AS pick_qty
    FROM order_req o
    JOIN inv_stock i
      ON i.product_id = o.product_id
     AND i.cum_inv_qty  > COALESCE(o.prev_cum_ord_qty,0)
     AND COALESCE(i.prev_cum_inv_qty,0) < o.cum_ord_qty
)

/* 4. Final pick-list */
SELECT
    product_id,
    aisle,
    position,
    ROUND(pick_qty,4)  AS pick_qty
FROM alloc
WHERE pick_qty > 0
ORDER BY orderline_id, aisle, position;