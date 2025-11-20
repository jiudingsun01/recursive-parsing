WITH
/* 1. what is on stock by 31-Dec-2018 (we assume the current content
      of table inventory reflects that level)                         */
start_inv AS (
    SELECT
        "product_id",
        SUM("qty") AS start_qty
    FROM inventory
    GROUP BY "product_id"
),

/* 2. minimum level and purchase batch size per product                */
params AS (
    SELECT
        pm."product_id",
        pm."qty_minimum"  AS min_qty,
        pm."qty_purchase" AS purchase_qty,
        COALESCE(si.start_qty,0) AS start_qty
    FROM product_minimums pm
    LEFT JOIN start_inv si
           ON si."product_id" = pm."product_id"
),

/* 3. 2019 sales (outgoing volume) per product & month                  */
sales_2019 AS (
    SELECT
        ol."product_id",
        DATE(orders."ordered",'start of month') AS mth,
        SUM(ol."qty") AS sales_qty
    FROM orderlines  AS ol
    JOIN orders      ON orders."id" = ol."order_id"
    WHERE orders."ordered" BETWEEN '2019-01-01' AND '2019-12-31'
    GROUP BY ol."product_id", DATE(orders."ordered",'start of month')
),

/* 4. recursive month-by-month inventory calculation                    */
inv_flow(product_id , mth , begin_inv , end_inv ,
         min_qty , purchase_qty , diff) AS (

    /* anchor : January 2019 */
    SELECT
        p.product_id,
        DATE('2019-01-01')                         AS mth,
        p.start_qty                                AS begin_inv,

        CASE
            WHEN (p.start_qty - COALESCE(s.sales_qty,0)) < p.min_qty
            THEN (p.start_qty - COALESCE(s.sales_qty,0)) + p.purchase_qty
            ELSE  (p.start_qty - COALESCE(s.sales_qty,0))
        END                                         AS end_inv,

        p.min_qty,
        p.purchase_qty,
        ABS(
            CASE
                WHEN (p.start_qty - COALESCE(s.sales_qty,0)) < p.min_qty
                THEN (p.start_qty - COALESCE(s.sales_qty,0)) + p.purchase_qty
                ELSE  (p.start_qty - COALESCE(s.sales_qty,0))
            END - p.min_qty)                       AS diff
    FROM params p
    LEFT JOIN sales_2019 s
           ON s.product_id = p.product_id
          AND s.mth = '2019-01-01'

    UNION ALL

    /* next months up to December 2019 */
    SELECT
        f.product_id,
        DATE(f.mth,'+1 month')                     AS mth,
        f.end_inv                                  AS begin_inv,

        CASE
            WHEN (f.end_inv - COALESCE(s2.sales_qty,0)) < f.min_qty
            THEN (f.end_inv - COALESCE(s2.sales_qty,0)) + f.purchase_qty
            ELSE  (f.end_inv - COALESCE(s2.sales_qty,0))
        END                                         AS end_inv,

        f.min_qty,
        f.purchase_qty,
        ABS(
            CASE
                WHEN (f.end_inv - COALESCE(s2.sales_qty,0)) < f.min_qty
                THEN (f.end_inv - COALESCE(s2.sales_qty,0)) + f.purchase_qty
                ELSE  (f.end_inv - COALESCE(s2.sales_qty,0))
            END - f.min_qty)                       AS diff
    FROM inv_flow f
    JOIN params p ON p.product_id = f.product_id
    JOIN (SELECT '2019-12-01' AS last_mth) lim
    LEFT JOIN sales_2019 s2
           ON s2.product_id = f.product_id
          AND s2.mth = DATE(f.mth,'+1 month')
    WHERE f.mth < lim.last_mth
),

/* 5. pick the month with the smallest absolute difference              */
best_month AS (
    SELECT
        product_id,
        mth,
        diff,
        ROW_NUMBER() OVER (PARTITION BY product_id
                           ORDER BY diff ASC, mth) AS rn
    FROM inv_flow
)

/* 6. final output                                                      */
SELECT
    product_id,
    mth  AS month,
    diff
FROM best_month
WHERE rn = 1
ORDER BY product_id;