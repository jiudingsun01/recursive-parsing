WITH order_reqs AS (           -- 1. How many units of every product are needed for order 423 ?
    SELECT 
        "product_id",
        SUM("qty") AS req_qty
    FROM   "orderlines"
    WHERE  "order_id" = 423
    GROUP  BY "product_id"
),
inv AS (                        -- 2. Rank the inventory in warehouse 1 by (oldest purchase + smallest lot)
    SELECT
        i."product_id",
        i."qty"                         AS inv_qty,
        p."purchased"                   AS purchased,
        l."aisle",
        l."position",
        /* running total of available stock per product in the chosen order */
        SUM(i."qty") OVER (
              PARTITION BY i."product_id"
              ORDER BY p."purchased", i."qty", i."id"
              ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW)            AS cum_qty,
        /* running total before this row (needed to calculate the slice to pick) */
        SUM(i."qty") OVER (
              PARTITION BY i."product_id"
              ORDER BY p."purchased", i."qty", i."id"
              ROWS BETWEEN UNBOUNDED PRECEDING AND 1 PRECEDING)            AS prev_cum_qty
    FROM   "inventory"  i
    JOIN   "locations"  l  ON l."id" = i."location_id"
    JOIN   "purchases"  p  ON p."id" = i."purchase_id"
    WHERE  l."warehouse" = 1                     -- only warehouse 1
      AND  i."qty"      > 0                      -- skip empty locations
      AND  i."product_id" IN (SELECT "product_id" FROM order_reqs)
),
calc AS (                       -- 3. Work out how much to pick from every location
    SELECT
        inv."product_id",
        inv."aisle",
        inv."position",
        CASE
            WHEN COALESCE(inv.prev_cum_qty,0) >= orq.req_qty          -- order already satisfied
                 THEN 0
            WHEN inv.cum_qty <= orq.req_qty                           -- take whole lot
                 THEN inv.inv_qty
            ELSE  orq.req_qty - COALESCE(inv.prev_cum_qty,0)          -- take the remaining needed
        END                                      AS pick_qty,
        inv."purchased",
        inv."inv_qty"
    FROM   inv
    JOIN   order_reqs  orq USING ("product_id")
)
-- 4. Final list of locations and quantities to pick
SELECT
    "product_id",
    "aisle",
    "position",
    ROUND(pick_qty,4) AS pick_qty
FROM   calc
WHERE  pick_qty > 0                 -- ignore rows where nothing is picked
ORDER  BY "product_id",
          purchased,                -- oldest purchase first
          inv_qty;                  -- then smaller lots first