WITH RECURSIVE
-- 1) start every product at its minimum level on 2018-12-01
inv AS (
    SELECT
        pm.product_id,
        DATE('2018-12-01')                 AS mth,
        pm.qty_minimum,
        pm.qty_purchase,
        pm.qty_minimum                     AS start_inv          -- opening stock for the month
    FROM product_minimums pm

    UNION ALL

    -- 2) month-by-month inventory progression for 2019
    SELECT
        inv.product_id,
        DATE(inv.mth, '+1 month')          AS mth,
        inv.qty_minimum,
        inv.qty_purchase,

        /* opening stock for next month  = closing stock (before restock) plus
           a purchase quantity when it falls below the minimum               */
        CASE
            WHEN (inv.start_inv - IFNULL(ms.qty,0)) < inv.qty_minimum
            THEN (inv.start_inv - IFNULL(ms.qty,0)) + inv.qty_purchase
            ELSE (inv.start_inv - IFNULL(ms.qty,0))
        END                               AS start_inv
    FROM inv
    LEFT JOIN monthly_sales  ms
           ON ms.product_id = inv.product_id
          AND ms.mth        = inv.mth
    WHERE inv.mth < '2019-12-01'          -- run until the row for 2019-12-01 is produced
),

-- 3) calculate end-of-month stock *before* any restock and its distance to the minimum
calc AS (
    SELECT
        i.product_id,
        i.mth,
        i.qty_minimum,
        i.start_inv                       AS opening_inv,
        IFNULL(ms.qty,0)                  AS sales_qty,
        (i.start_inv - IFNULL(ms.qty,0))  AS ending_inv_pre,
        ABS(i.start_inv - IFNULL(ms.qty,0) - i.qty_minimum) AS diff_to_min
    FROM inv i
    LEFT JOIN monthly_sales ms
           ON ms.product_id = i.product_id
          AND ms.mth        = i.mth
    WHERE i.mth BETWEEN '2019-01-01' AND '2019-12-01'
),

-- 4) pick, per product, the 2019 month with the smallest absolute difference
ranked AS (
    SELECT
        c.*,
        ROW_NUMBER() OVER (PARTITION BY c.product_id
                           ORDER BY c.diff_to_min, c.mth) AS rn
    FROM calc c
)

SELECT
    product_id,
    mth        AS month_with_min_difference,
    diff_to_min
FROM ranked
WHERE rn = 1
ORDER BY product_id;