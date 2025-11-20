WITH
/*---------------------------------------------------------
  1.  Start-of-run stock level (taken as the quantity that is
      physically in the warehouse at the end of 2018-12-01)
---------------------------------------------------------*/
start AS (
    SELECT  pm.product_id,
            COALESCE(SUM(i.qty),0)              AS start_qty,
            pm.qty_minimum,
            pm.qty_purchase
    FROM    product_minimums  AS pm
    LEFT JOIN inventory       AS i
           ON i.product_id = pm.product_id
    GROUP BY pm.product_id
),
/*---------------------------------------------------------
  2.  Recursive month-by-month inventory calculation.
      – begin at 2018-12-01 with the start stock
      – for every next month subtract the budgeted quantity
        (taken from monthly_budget, default 0)
      – if the closing stock would fall below the minimum
        level, add exactly one purchase batch (qty_purchase)
---------------------------------------------------------*/
inv(product_id , mth , ending_inv , qty_minimum , qty_purchase) AS (
    /* 2018-12-01 : opening position                                       */
    SELECT  s.product_id,
            '2018-12-01'               AS mth,
            s.start_qty                AS ending_inv,
            s.qty_minimum,
            s.qty_purchase
    FROM    start AS s
    
    UNION ALL
    
    /* Follow-on months up to 2019-12-01                                   */
    SELECT  inv.product_id,
            date(inv.mth,'+1 month')   AS mth,
            /* demand for next month                                       */
            CASE
                 WHEN (inv.ending_inv -
                       COALESCE((SELECT mb.qty
                                   FROM monthly_budget AS mb
                                  WHERE mb.product_id = inv.product_id
                                    AND mb.mth       = date(inv.mth,'+1 month')
                                ),0)
                      ) < inv.qty_minimum
                 /* restock with one purchase batch                        */
                 THEN (inv.ending_inv -
                       COALESCE((SELECT mb.qty
                                   FROM monthly_budget AS mb
                                  WHERE mb.product_id = inv.product_id
                                    AND mb.mth       = date(inv.mth,'+1 month')
                                ),0)
                      ) + inv.qty_purchase
                 /* no restock needed                                      */
                 ELSE (inv.ending_inv -
                       COALESCE((SELECT mb.qty
                                   FROM monthly_budget AS mb
                                  WHERE mb.product_id = inv.product_id
                                    AND mb.mth       = date(inv.mth,'+1 month')
                                ),0)
                      )
            END                        AS ending_inv,
            inv.qty_minimum,
            inv.qty_purchase
    FROM    inv
    WHERE   inv.mth < '2019-12-01'     /* stop once 2019-12-01 is produced */
),
/*---------------------------------------------------------
  3.  Work out the absolute difference to the minimum for
      every product/month within 2019
---------------------------------------------------------*/
diffs AS (
    SELECT  product_id,
            mth,
            ABS(ending_inv - qty_minimum) AS diff
    FROM    inv
    WHERE   mth BETWEEN '2019-01-01' AND '2019-12-01'
),
/*---------------------------------------------------------
  4.  Pick, per product, the month with the smallest
      difference (ties resolved by choosing the earliest
      month)
---------------------------------------------------------*/
ranked AS (
    SELECT  product_id,
            mth,
            diff,
            ROW_NUMBER() OVER (PARTITION BY product_id
                               ORDER BY diff, mth) AS rn
    FROM    diffs
)
SELECT  product_id,
        mth,
        diff
FROM    ranked
WHERE   rn = 1
ORDER BY product_id;