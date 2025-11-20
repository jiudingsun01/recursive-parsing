WITH
-- the 12 months of 2019
months(mth) AS (
    SELECT '2019-01-01'
    UNION ALL
    SELECT date(mth,'start of month','+1 month')
    FROM months
    WHERE mth<'2019-12-01'
),

/*  starting position for every product that has a minimum level defined   */
product_start AS (
    SELECT  pm.product_id,
            IFNULL(SUM(i.qty),0)          AS start_qty,          -- December-2018 ending stock
            pm.qty_minimum,                                    -- minimum level
            pm.qty_purchase                                   -- lot size when we re-stock
    FROM product_minimums pm
    LEFT JOIN inventory i
           ON i.product_id = pm.product_id
    GROUP BY pm.product_id
),

/*  quantities sold per product and month during 2019                      */
sales AS (
    SELECT  ol.product_id,
            date(strftime('%Y-%m-01',o.ordered)) AS mth,
            SUM(ol.qty)                          AS sales_qty
    FROM orderlines  ol
    JOIN orders      o  ON o.id = ol.order_id
    WHERE o.ordered BETWEEN '2019-01-01' AND '2019-12-31'
    GROUP BY ol.product_id, mth
),

/*  make sure we have a row for every product / month combination          */
prod_months AS (
    SELECT ps.product_id , m.mth
    FROM product_start ps
    CROSS JOIN months m
),

/*  bring everything together                                              */
base AS (
    SELECT  pm.product_id,
            pm.mth,
            COALESCE(s.sales_qty,0)        AS sales_qty,
            ps.qty_minimum,
            ps.qty_purchase,
            ps.start_qty
    FROM prod_months pm
    JOIN product_start ps  ON ps.product_id = pm.product_id
    LEFT JOIN sales      s ON s.product_id = pm.product_id
                          AND s.mth        = pm.mth
),

/*  recursive calculation of month-end inventory                           */
inventory_run (product_id, mth, end_inv) AS (
    /* first month – use December-2018 stock as the opening balance        */
    SELECT  product_id,
            mth,
            CASE
                WHEN start_qty - sales_qty < qty_minimum
                THEN start_qty - sales_qty + qty_purchase      -- re-stock
                ELSE start_qty - sales_qty
            END
    FROM base
    WHERE mth = '2019-01-01'

    UNION ALL

    /* following months – opening balance is previous month’s ending stock */
    SELECT  b.product_id,
            b.mth,
            CASE
                WHEN ir.end_inv - b.sales_qty < b.qty_minimum
                THEN ir.end_inv - b.sales_qty + b.qty_purchase  -- re-stock
                ELSE ir.end_inv - b.sales_qty
            END
    FROM inventory_run ir
    JOIN base          b
      ON b.product_id = ir.product_id
     AND b.mth        = date(ir.mth,'start of month','+1 month')
),

/*  absolute difference from minimum for each month                        */
inv_diff AS (
    SELECT  ir.product_id,
            ir.mth,
            ABS(ir.end_inv - ps.qty_minimum) AS diff
    FROM inventory_run ir
    JOIN product_start ps ON ps.product_id = ir.product_id
),

/*  pick the month with the smallest difference (earliest if tie)          */
best_month AS (
    SELECT  product_id,
            mth,
            diff,
            ROW_NUMBER() OVER (PARTITION BY product_id
                               ORDER BY diff, mth) AS rn
    FROM inv_diff
)

SELECT  product_id,
        mth  AS month_with_smallest_gap,
        diff AS absolute_difference
FROM best_month
WHERE rn = 1
ORDER BY product_id;