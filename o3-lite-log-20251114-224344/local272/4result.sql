WITH
/* 1. quantities that have to be picked for order 423            */
order_items AS (
    SELECT 
        "product_id",
        "qty"   AS required_qty
    FROM   "orderlines"
    WHERE  "order_id" = 423
),
/* 2. all inventory for those products, but only in warehouse 1  */
inv AS (
    SELECT
        i."id"          AS inventory_id,
        i."product_id",
        l."aisle",
        l."position",
        i."qty"         AS inv_qty,
        pu."purchased"  -- used for “earlier-purchased-first” rule
    FROM   "inventory"  i
    JOIN   "locations"  l  ON l."id" = i."location_id"
    JOIN   "purchases"  pu ON pu."id" = i."purchase_id"
    WHERE  l."warehouse" = 1
      AND  i."product_id" IN (SELECT "product_id" FROM order_items)
),
/* 3. order the inventory (earlier purchase date, then smaller qty)  
      and calculate a running total per product                    */
ordered_inv AS (
    SELECT
        inventory_id,
        product_id,
        aisle,
        position,
        inv_qty,
        purchased,
        SUM(inv_qty) OVER (
            PARTITION BY product_id
            ORDER BY purchased, inv_qty, inventory_id
            ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW
        )                                   AS cum_qty,
        inv_qty + 0                         AS this_row_qty       -- keeps original qty
    FROM   inv
    ORDER BY product_id, purchased, inv_qty, inventory_id
),
/* 4. decide how much to pick from every location                  */
calc AS (
    SELECT
        oi.product_id,
        oi.required_qty,
        o.aisle,
        o.position,
        CASE
            /* nothing to pick if requirement already satisfied before this row */
            WHEN (o.cum_qty - o.this_row_qty) >= oi.required_qty THEN 0
            /* take just what is still needed if this row would overshoot */
            WHEN  o.cum_qty  >  oi.required_qty THEN 
                  oi.required_qty - (o.cum_qty - o.this_row_qty)
            /* otherwise take the whole lot from this location             */
            ELSE  o.this_row_qty
        END                                     AS pick_qty,
        purchased,
        o.inventory_id
    FROM   ordered_inv  o
    JOIN   order_items  oi
           ON oi.product_id = o.product_id
)
/* 5. final list of pick-lines (only rows where something is picked) */
SELECT
    product_id,
    aisle,
    position,
    pick_qty
FROM   calc
WHERE  pick_qty > 0
ORDER BY 
    product_id,
    purchased,        -- earliest purchases first
    pick_qty,         -- smaller quantities first (when same date)
    inventory_id;