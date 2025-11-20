WITH RECURSIVE
/* 1. products that have minimum/ purchase settings                         */
prod_min AS (
    SELECT product_id ,
           qty_minimum ,
           qty_purchase
    FROM   product_minimums
),

/* 2. physical stock that is on-hand at the end of 2018-12 (start level)    */
start_inv AS (
    SELECT   product_id ,
             SUM(qty) AS qty
    FROM     inventory
    GROUP BY product_id
),

/* 3. quantity sold per product per month in 2019                           */
monthly_sold AS (
    SELECT  ol.product_id ,
            date(substr(o.ordered , 1 , 7) || '-01') AS mth ,
            SUM(ol.qty)                              AS sold
    FROM    orderlines  ol
    JOIN    orders      o  ON o.id = ol.order_id
    WHERE   o.ordered >= '2019-01-01'
      AND   o.ordered <  '2020-01-01'
    GROUP BY ol.product_id , mth
),

/* 4. seed row : inventory position as of 2018-12-01                        */
base AS (
    SELECT pm.product_id                                       ,
           '2018-12-01'              AS mth                    ,
           COALESCE(si.qty , 0)      AS ending_inv             ,
           pm.qty_minimum            ,
           pm.qty_purchase
    FROM   prod_min pm
    LEFT JOIN start_inv si
           ON si.product_id = pm.product_id
),

/* 5. recursive month-by-month simulation for 2019                          */
recursive_inv(product_id , mth , ending_inv , qty_minimum , qty_purchase) AS (
    /* start with 2018-12                                                     */
    SELECT  product_id , mth , ending_inv , qty_minimum , qty_purchase
    FROM    base

    UNION ALL

    /* step forward one month, subtract sales, restock if needed             */
    SELECT  r.product_id                                    ,
            date(r.mth , '+1 month')                        AS mth ,
            CASE
                 WHEN (r.ending_inv - COALESCE(ms.sold , 0)) < r.qty_minimum
                      THEN (r.ending_inv - COALESCE(ms.sold , 0)) + r.qty_purchase
                 ELSE (r.ending_inv - COALESCE(ms.sold , 0))
            END                                             AS ending_inv ,
            r.qty_minimum                                   ,
            r.qty_purchase
    FROM    recursive_inv r
    LEFT JOIN monthly_sold ms
           ON ms.product_id = r.product_id
          AND ms.mth        = date(r.mth , '+1 month')
    /* stop after generating 2019-12                                          */
    WHERE   r.mth < '2019-12-01'
),

/* 6. absolute differences for the twelve months of 2019                    */
diffs AS (
    SELECT  product_id ,
            mth ,
            ABS(ending_inv - qty_minimum) AS abs_diff
    FROM    recursive_inv
    WHERE   mth BETWEEN '2019-01-01' AND '2019-12-01'
),

/* 7. pick the month with the smallest difference per product               */
ranked AS (
    SELECT  d.* ,
            ROW_NUMBER() OVER (PARTITION BY product_id
                               ORDER BY abs_diff , mth) AS rn
    FROM    diffs d
)

SELECT  product_id ,
        mth  AS month ,
        abs_diff
FROM    ranked
WHERE   rn = 1
ORDER BY product_id;