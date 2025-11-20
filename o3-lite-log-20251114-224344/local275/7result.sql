/* Products whose seasonality-adjusted sales ratio (actual ÷ centred
   3-month moving average) exceeded 2 for every month in 2017.           */

WITH monthly AS (                  -- raw data with proper dates
    SELECT product_id,
           DATE(mth) AS mth,
           qty
    FROM   monthly_sales
),
ma3 AS (                           -- centred 3-month moving average
    SELECT product_id,
           mth,
           qty,
           AVG(qty) OVER (
                 PARTITION BY product_id
                 ORDER BY mth
                 ROWS BETWEEN 1 PRECEDING AND 1 FOLLOWING
           ) AS mov_avg
    FROM   monthly
),
ratio AS (                         -- ratio of actual to moving average
    SELECT product_id,
           mth,
           qty / mov_avg AS ratio
    FROM   ma3
    WHERE  mov_avg IS NOT NULL
),
qualified AS (                     -- keep products meeting the rule
    SELECT product_id
    FROM   ratio
    WHERE  STRFTIME('%Y', mth) = '2017'
      AND  ratio > 2
    GROUP  BY product_id
    HAVING COUNT(*) = 12           -- all 12 months satisfy the condition
),
result_set AS (                    -- final product list
    SELECT p.id   AS product_id,
           p.name AS product_name
    FROM   products p
    JOIN   qualified q
          ON p.id = q.product_id
)
SELECT *
FROM   result_set

UNION ALL                          -- fallback message if none qualify
SELECT NULL AS product_id,
       'No product qualifies' AS product_name
WHERE  NOT EXISTS (SELECT 1 FROM result_set);