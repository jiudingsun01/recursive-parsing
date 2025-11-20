WITH
-- 1.  All months in 2019
mths(mth) AS (
    VALUES ('2019-01-01')
    UNION ALL
    SELECT date(mth,'+1 month')
    FROM   mths
    WHERE  mth < '2019-12-01'
),

-- 2.  2019 sales per product per month
sales AS (
    SELECT  product_id,
            mth,
            SUM(qty) AS sales_qty
    FROM    monthly_sales
    WHERE   mth BETWEEN '2019-01-01' AND '2019-12-31'
    GROUP BY product_id , mth
),

-- 3.  Starting inventory on 2018-12-31 together with min / purchase rules
prod_start AS (
    SELECT  pm.product_id,
            COALESCE(SUM(i.qty),0)          AS start_inv,
            pm.qty_minimum                  AS min_qty,
            pm.qty_purchase                 AS purchase_qty
    FROM    product_minimums  pm
    LEFT JOIN inventory       i
           ON i.product_id = pm.product_id          -- current stock assumed as 2018-12 ending stock
    GROUP BY pm.product_id
),

-- 4.  Recursive monthly inventory calculation for 2019
inv_calc(product_id,mth,start_inv,sales_qty,end_inv,min_qty,purchase_qty) AS (
        -- January 2019 (base step)
        SELECT  ps.product_id,
                '2019-01-01'                                   AS mth,
                ps.start_inv                                   AS start_inv,
                COALESCE(s.sales_qty,0)                        AS sales_qty,
                CASE
                    WHEN ps.start_inv - COALESCE(s.sales_qty,0) < ps.min_qty
                         THEN ps.start_inv - COALESCE(s.sales_qty,0) + ps.purchase_qty
                    ELSE ps.start_inv - COALESCE(s.sales_qty,0)
                END                                            AS end_inv,
                ps.min_qty,
                ps.purchase_qty
        FROM    prod_start  ps
        LEFT JOIN sales     s
               ON s.product_id = ps.product_id
              AND s.mth       = '2019-01-01'

    UNION ALL
        -- the remaining months
        SELECT  ic.product_id,
                date(ic.mth,'+1 month')                        AS mth,
                ic.end_inv                                     AS start_inv,
                COALESCE(s2.sales_qty,0)                       AS sales_qty,
                CASE
                    WHEN ic.end_inv - COALESCE(s2.sales_qty,0) < ic.min_qty
                         THEN ic.end_inv - COALESCE(s2.sales_qty,0) + ic.purchase_qty
                    ELSE ic.end_inv - COALESCE(s2.sales_qty,0)
                END                                            AS end_inv,
                ic.min_qty,
                ic.purchase_qty
        FROM    inv_calc       ic
        JOIN    mths           nxt
               ON nxt.mth = date(ic.mth,'+1 month')            -- keep inside 2019
        LEFT JOIN sales        s2
               ON s2.product_id = ic.product_id
              AND s2.mth       = nxt.mth
)

-- 5.  Pick, for every product, the 2019 month with the smallest |ending-inventory – minimum|
SELECT  product_id,
        mth,
        ABS(end_inv - min_qty)      AS abs_difference
FROM   (
        SELECT  *,
                ROW_NUMBER() OVER (PARTITION BY product_id
                                   ORDER BY ABS(end_inv - min_qty), mth) AS rn
        FROM    inv_calc
      )
WHERE   rn = 1
ORDER BY product_id;