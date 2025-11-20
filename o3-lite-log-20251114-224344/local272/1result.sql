WITH
/* 1. Order-lines for order 423 with running totals per product               */
order_lines AS (
    SELECT
        ol.id                     AS orderline_id,
        ol.product_id,
        ol.qty,
        /* cumulative quantity BEFORE this line (per product)                */
        COALESCE(
            SUM(ol.qty) OVER (
                PARTITION BY ol.product_id
                ORDER BY ol.id
                ROWS BETWEEN UNBOUNDED PRECEDING AND 1 PRECEDING
            ),0
        )                          AS cum_before,
        /* cumulative quantity AFTER this line (per product)                 */
        SUM(ol.qty) OVER (
            PARTITION BY ol.product_id
            ORDER BY ol.id
            ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW
        )                          AS cum_after
    FROM orderlines ol
    WHERE ol.order_id = 423
),
/* 2. Inventory in warehouse 1, ordered by oldest purchase + smallest stock   */
inv AS (
    SELECT
        i.id                       AS inventory_id,
        i.product_id,
        i.qty,
        l.aisle,
        l.position,
        COALESCE(
            SUM(i.qty) OVER (
                PARTITION BY i.product_id
                ORDER BY p.purchased, i.qty, i.id
                ROWS BETWEEN UNBOUNDED PRECEDING AND 1 PRECEDING
            ),0
        )                          AS inv_before,
        SUM(i.qty) OVER (
            PARTITION BY i.product_id
            ORDER BY p.purchased, i.qty, i.id
            ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW
        )                          AS inv_after
    FROM inventory      i
    JOIN locations      l ON l.id = i.location_id
    LEFT JOIN purchases p ON p.id = i.purchase_id
    WHERE l.warehouse = 1          -- only warehouse 1
)
/* 3. Match the running windows of order demand with the running windows
      of inventory – this “splits” each order-line into the exact pick rows   */
SELECT
    ol.orderline_id,
    ol.product_id,
    inv.aisle,
    inv.position,
    /* exact quantity to pick from this location for this order-line         */
    (CASE WHEN inv.inv_after < ol.cum_after THEN inv.inv_after ELSE ol.cum_after END) -
    (CASE WHEN inv.inv_before > ol.cum_before THEN inv.inv_before ELSE ol.cum_before END)
        AS qty_to_pick
FROM order_lines  ol
JOIN inv          ON  inv.product_id = ol.product_id
                 AND inv.inv_after  > ol.cum_before   -- some stock after previous demand
                 AND inv.inv_before < ol.cum_after    -- some stock still needed
WHERE
    /* only positive pick quantities */
    ((CASE WHEN inv.inv_after < ol.cum_after THEN inv.inv_after ELSE ol.cum_after END) -
     (CASE WHEN inv.inv_before > ol.cum_before THEN inv.inv_before ELSE ol.cum_before END)) > 0
ORDER BY
    ol.orderline_id,
    inv.inv_before;          -- respects inventory priority (oldest / smallest)