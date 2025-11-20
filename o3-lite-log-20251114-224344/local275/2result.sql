/* ===============================================================
   Products whose seasonality–adjusted sales ratio (Actual ÷
   centred-moving-average) stayed above 2.0 every month in 2017.
   If no such product exists, return one row saying so.
=================================================================*/
WITH sales AS (                              -- 1. use data from Jan-2016 forward
    SELECT
        product_id,
        DATE(mth) AS mth_date,
        qty
    FROM monthly_sales
    WHERE mth >= '2016-01-01'
),
/* ---------------------------------------------------------------
   2. 13-month centred moving average  (6 months before + current
      month + 6 months after = 13 points)
----------------------------------------------------------------*/
cma AS (
    SELECT
        product_id,
        mth_date,
        qty,
        AVG(qty) OVER (
            PARTITION BY product_id
            ORDER BY mth_date
            ROWS BETWEEN 6 PRECEDING AND 6 FOLLOWING
        ) AS cma_qty
    FROM sales
    WHERE qty IS NOT NULL
),
/* ---------------------------------------------------------------
   3.  Seasonality-adjusted ratio  (Actual ÷ CMA)
----------------------------------------------------------------*/
ratios AS (
    SELECT
        product_id,
        mth_date,
        qty / cma_qty AS ratio
    FROM cma
    WHERE cma_qty IS NOT NULL
),
/* ---------------------------------------------------------------
   4. Products that meet the criterion in every month of 2017
----------------------------------------------------------------*/
qualifying AS (
    SELECT
        p.id   AS product_id,
        p.name AS product_name
    FROM ratios r
    JOIN products p ON p.id = r.product_id
    WHERE strftime('%Y', r.mth_date) = '2017'
    GROUP BY p.id, p.name
    HAVING COUNT(*) = 12                -- all 12 months present
       AND MIN(ratio)  > 2.0            -- ratio above 2 for every month
)
/* ---------------------------------------------------------------
   5. Final output – either the qualifying products or a single
      row indicating none were found.
----------------------------------------------------------------*/
SELECT *
FROM qualifying
UNION ALL
SELECT NULL AS product_id,
       'None (no product kept ratio > 2 for all months in 2017)' AS product_name
WHERE NOT EXISTS (SELECT 1 FROM qualifying);