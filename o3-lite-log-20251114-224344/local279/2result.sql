WITH RECURSIVE
/* 1.  All months in 2019, expressed as the first day of month            */
months(mth) AS (
    VALUES('2019-01-01')
    UNION ALL
    SELECT date(mth,'start of month','+1 month')
    FROM   months
    WHERE  mth < '2019-12-01'
),

/* 2.  Minimum / Re-order quantities and the stock that is on hand
       on the last day of 2018 (purchases ­ sales up to 2018-12-31)       */
initial AS (
    SELECT  pm.product_id,
            pm.qty_minimum       AS qty_min,
            pm.qty_purchase      AS qty_restock,
            COALESCE(pur.qty,0) 
          - COALESCE(sal.qty,0)  AS start_inv
    FROM    product_minimums pm
    LEFT JOIN (
        SELECT  product_id , SUM(qty) AS qty
        FROM    purchases
        WHERE   date(purchased) < '2019-01-01'
        GROUP BY product_id
    ) pur USING (product_id)
    LEFT JOIN (
        SELECT  ol.product_id , SUM(ol.qty) AS qty
        FROM    orderlines  ol
        JOIN    orders o ON o.id = ol."order_id"
        WHERE   date(o.ordered) < '2019-01-01'
        GROUP BY ol.product_id
    ) sal ON sal.product_id = pm.product_id
),

/* 3.  Actual purchases and sales per product per month in 2019           */
purch_2019 AS (
    SELECT  date(purchased,'start of month') AS mth,
            product_id,
            SUM(qty) AS qty
    FROM    purchases
    WHERE   purchased BETWEEN '2019-01-01' AND '2019-12-31'
    GROUP BY product_id, mth
),
sales_2019 AS (
    SELECT  date(o.ordered,'start of month') AS mth,
            ol.product_id,
            SUM(ol.qty) AS qty
    FROM    orderlines ol
    JOIN    orders o ON o.id = ol."order_id"
    WHERE   o.ordered BETWEEN '2019-01-01' AND '2019-12-31'
    GROUP BY ol.product_id, mth
),

/* 4.  Cross product / month matrix with monthly in- / out-flows          */
month_data AS (
    SELECT  i.product_id,
            m.mth,
            i.qty_min,
            i.qty_restock,
            i.start_inv,                         -- only used for Jan-2019 anchor
            COALESCE(pu.qty,0)  AS purch_qty,
            COALESCE(sa.qty,0)  AS sales_qty
    FROM    initial i
    CROSS JOIN months m
    LEFT  JOIN purch_2019 pu
           ON pu.product_id = i.product_id
          AND pu.mth        = m.mth
    LEFT  JOIN sales_2019 sa
           ON sa.product_id = i.product_id
          AND sa.mth        = m.mth
),

/* 5.  Recursive inventory calculation month by month                     */
inventory(product_id , mth , end_inv , qty_min) AS (
    /* anchor – January 2019 */
    SELECT  product_id,
            mth,
            CASE
              WHEN start_inv + purch_qty - sales_qty < qty_min
              THEN start_inv + purch_qty - sales_qty + qty_restock
              ELSE start_inv + purch_qty - sales_qty
            END                                                    AS end_inv,
            qty_min
    FROM    month_data
    WHERE   mth = '2019-01-01'
    
    UNION ALL
    
    /* step – subsequent months                                           */
    SELECT  md.product_id,
            md.mth,
            CASE
              WHEN inv.end_inv + md.purch_qty - md.sales_qty < md.qty_min
              THEN inv.end_inv + md.purch_qty - md.sales_qty + md.qty_restock
              ELSE inv.end_inv + md.purch_qty - md.sales_qty
            END                                                    AS end_inv,
            md.qty_min
    FROM    inventory  AS inv
    JOIN    month_data AS md
         ON md.product_id = inv.product_id
        AND md.mth        = date(inv.mth,'start of month','+1 month')
)

/* 6.  For every product pick the 2019 month with the smallest
       absolute gap to the minimum                                       */
SELECT  product_id,
        mth  AS month,
        ABS(end_inv - qty_min)        AS abs_difference
FROM   (
        SELECT  product_id ,
                mth ,
                end_inv ,
                qty_min ,
                ROW_NUMBER() OVER (PARTITION BY product_id
                                   ORDER BY ABS(end_inv - qty_min) , mth) AS rn
        FROM    inventory
       )
WHERE  rn = 1
ORDER BY product_id;