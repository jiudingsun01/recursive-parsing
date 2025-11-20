WITH
/* 1. Quantity required for every product on order 423 */
order_need AS (
    SELECT
        ol.product_id,
        SUM(ol.qty) AS need_qty
    FROM orderlines AS ol
    WHERE ol.order_id = 423
    GROUP BY ol.product_id
),

/* 2. Inventory in warehouse 1 for those products, with purchase date */
inv AS (
    SELECT
        i.id          AS inventory_id,
        i.product_id,
        i.qty         AS inv_qty,
        p.purchased,              -- purchase date (FIFO)
        l.aisle,
        l.position
    FROM inventory  AS i
    JOIN locations  AS l  ON l.id = i.location_id
    JOIN purchases  AS p  ON p.id = i.purchase_id
    WHERE l.warehouse = 1
      AND i.product_id IN (SELECT product_id FROM order_need)
),

/* 3. Rank inventory rows per product by purchase date (earlier first) and smaller qty */
inv_ranked AS (
    SELECT
        v.*,
        SUM(v.inv_qty) OVER (PARTITION BY v.product_id
                             ORDER BY v.purchased, v.inv_qty, v.inventory_id) AS cum_inv_qty
    FROM inv AS v
),

/* 4. Compute how much to pick from each location */
calc AS (
    SELECT
        r.product_id,
        r.aisle,
        r.position,
        CASE
            WHEN (r.cum_inv_qty - r.inv_qty) >= n.need_qty
                 THEN 0                                            -- already satisfied before this row
            WHEN  r.cum_inv_qty  >  n.need_qty
                 THEN n.need_qty - (r.cum_inv_qty - r.inv_qty)     -- take only what’s still needed
            ELSE r.inv_qty                                         -- take all available here
        END AS pick_qty,
        r.purchased,
        r.inv_qty,
        r.inventory_id
    FROM inv_ranked AS r
    JOIN order_need  AS n  ON n.product_id = r.product_id
)

/* 5. Final answer */
SELECT
    product_id,
    aisle,
    position,
    pick_qty
FROM calc
WHERE pick_qty > 0
ORDER BY product_id, purchased, inv_qty, inventory_id;