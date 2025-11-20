WITH month_data AS (      -- 1) 36 months of history (Jan-2016 … Dec-2018) + time index
    SELECT  product_id,
            mth,
            qty,
            ROW_NUMBER() OVER (PARTITION BY product_id ORDER BY mth) AS t
    FROM    monthly_sales
    WHERE   product_id IN (4160, 7790)
      AND   mth BETWEEN '2016-01-01' AND '2018-12-31'
),
first_36 AS (             -- keep only the first 36 time steps
    SELECT * 
    FROM   month_data
    WHERE  t <= 36
),
w_data AS (                -- 2) add seasonality-based weights
    SELECT  product_id,
            t,
            qty,
            CASE WHEN t BETWEEN 7 AND 30 THEN 2.0 ELSE 1.0 END      AS w,
            t                                                     AS x
    FROM    first_36
),
stats AS (                 -- 3) pre-compute weighted sums for regression
    SELECT  product_id,
            SUM(w)                   AS sw,
            SUM(w * x)               AS swx,
            SUM(w * qty)             AS swy,
            SUM(w * x * x)           AS swx2,
            SUM(w * x * qty)         AS swxy
    FROM    w_data
    GROUP  BY product_id
),
coeff AS (                 -- 4) obtain weighted-LS slope & intercept
    SELECT  product_id,
            (sw * swxy - swx * swy) * 1.0 / (sw * swx2 - swx * swx)               AS slope,
            (swy - ((sw * swxy - swx * swy) * 1.0 / (sw * swx2 - swx * swx)) * swx) 
                    * 1.0 / sw                                                    AS intercept
    FROM    stats
),
-- 5) create a series for the 2018 time steps (t = 25 … 36)
series(t) AS (
    SELECT 25 UNION ALL
    SELECT t + 1 FROM series WHERE t < 36
),
forecast AS (              -- 6) forecast 2018 monthly sales
    SELECT  c.product_id,
            s.t,
            c.intercept + c.slope * s.t AS pred_qty
    FROM    coeff c
    CROSS JOIN series s
),
annual AS (                -- 7) annual forecast per product (sum of 12 months)
    SELECT  product_id,
            SUM(pred_qty) AS annual_forecast
    FROM    forecast
    GROUP  BY product_id
)
-- 8) average of the two products’ annual forecasts
SELECT ROUND(AVG(annual_forecast), 4) AS avg_annual_forecast_2018
FROM   annual;