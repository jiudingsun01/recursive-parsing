WITH cma AS (                 -- 3-month centred moving average
    SELECT  product_id,
            mth,
            qty,
            AVG(qty) OVER (
                PARTITION BY product_id
                ORDER BY mth
                ROWS BETWEEN 1 PRECEDING AND 1 FOLLOWING
            ) AS cma
    FROM    monthly_sales
),
ratio_all AS (                -- ratio of actual to centred MA, plus month number
    SELECT  product_id,
            mth,
            qty,
            cma,
            qty * 1.0 / cma              AS raw_ratio,
            CAST(strftime('%m', mth) AS INTEGER) AS mon
    FROM    cma
    WHERE   cma IS NOT NULL
),
season_index AS (             -- average ratio per product & calendar-month
    SELECT  product_id,
            mon,
            AVG(raw_ratio) AS season_idx
    FROM    ratio_all
    GROUP BY product_id, mon
),
adj_sales AS (                 -- seasonality-adjusted sales ratio
    SELECT  r.product_id,
            r.mth,
            r.mon,
            r.qty / season_idx AS adj_ratio
    FROM    ratio_all AS r
    JOIN    season_index AS s
           ON s.product_id = r.product_id
          AND s.mon        = r.mon
),
year2017 AS (                  -- keep only months in 2017
    SELECT  *
    FROM    adj_sales
    WHERE   mth >= '2017-01-01' AND mth < '2018-01-01'
),
qualified AS (
    SELECT  product_id
    FROM    year2017
    GROUP BY product_id
    HAVING  COUNT(DISTINCT mon) = 12       -- data for every month of 2017
       AND  MIN(adj_ratio) > 2             -- always above 2
)
SELECT  p.id,
        p.name
FROM    products AS p
JOIN    qualified AS q
      ON p.id = q.product_id
ORDER BY p.id;