WITH RECURSIVE
/* 1.  Build a month calendar from 2018-01-01 to 2019-12-01 */
months(mth) AS (
    SELECT DATE('2018-01-01')
    UNION ALL
    SELECT DATE(mth,'+1 month') 
    FROM   months
    WHERE  mth<'2019-12-01'
),

/* 2.  Sales per product per month (0 when missing)            */
sales AS (
    SELECT  product_id,
            mth,
            SUM(qty) AS qty
    FROM    monthly_sales
    WHERE   mth BETWEEN '2018-01-01' AND '2019-12-01'
    GROUP BY product_id, mth
),

/* 3.  Products we have minimum data for                       */
prod AS (
    SELECT  product_id,
            qty_minimum,
            qty_purchase
    FROM    product_minimums
),

/* 4.  Recursive inventory calculation starting Jan-2018       */
inv(product_id,mth,begin_inv,sales_qty,end_inv,qty_min,qty_purch) AS (

    /* anchor row – first month (2018-01-01) for every product */
    SELECT  p.product_id,
            m.mth,
            p.qty_purchase                                   AS begin_inv,
            COALESCE(s.qty,0)                                AS sales_qty,
            CASE
                 WHEN p.qty_purchase - COALESCE(s.qty,0) < p.qty_minimum
                 THEN p.qty_purchase - COALESCE(s.qty,0) + p.qty_purchase
                 ELSE p.qty_purchase - COALESCE(s.qty,0)
            END                                              AS end_inv,
            p.qty_minimum,
            p.qty_purchase
    FROM    prod   p
    JOIN    months m                    ON m.mth = '2018-01-01'
    LEFT    JOIN sales  s               ON s.product_id = p.product_id
                                        AND s.mth       = m.mth

    UNION ALL

    /* recursive step – move to next month                     */
    SELECT  i.product_id,
            m_next.mth,
            i.end_inv                                       AS begin_inv,
            COALESCE(s_next.qty,0)                          AS sales_qty,
            CASE
                 WHEN i.end_inv - COALESCE(s_next.qty,0) < i.qty_min
                 THEN i.end_inv - COALESCE(s_next.qty,0) + i.qty_purch
                 ELSE i.end_inv - COALESCE(s_next.qty,0)
            END                                             AS end_inv,
            i.qty_min,
            i.qty_purch
    FROM    inv i
    JOIN    months m_next        ON m_next.mth = DATE(i.mth,'+1 month')
    LEFT    JOIN sales  s_next   ON s_next.product_id = i.product_id
                                AND s_next.mth       = m_next.mth
)

/* 5.  Keep only 2019 months and compute the absolute diff     */
,inv2019 AS (
    SELECT  product_id,
            mth,
            ABS(end_inv - qty_min) AS diff
    FROM    inv
    WHERE   mth BETWEEN '2019-01-01' AND '2019-12-01'
)

/* 6.  Lowest difference per product (earliest month on ties) */
SELECT  i.product_id,
        MIN(i.mth) AS month,
        i.diff
FROM    inv2019 i
JOIN   (SELECT product_id, MIN(diff) AS mindiff
        FROM   inv2019
        GROUP  BY product_id) md
        ON  i.product_id = md.product_id
        AND i.diff       = md.mindiff
GROUP BY i.product_id, i.diff
ORDER BY i.product_id;