WITH
-- create the 12 month-indexes that belong to calendar year 2018  
months_2018(t) AS (
    SELECT 25
    UNION ALL
    SELECT t + 1 FROM months_2018 WHERE t < 36
),
-- tag the first 36 available rows per product (starting 2016-01-01)
ranked AS (
    SELECT
        product_id,
        mth,
        qty,
        ROW_NUMBER() OVER (PARTITION BY product_id ORDER BY mth) AS t
    FROM monthly_sales
    WHERE product_id IN (4160, 7790)
          AND mth >= '2016-01-01'
),
-- apply extra weight to observations from time-steps 7-30
weighted AS (
    SELECT
        product_id,
        t,
        qty,
        CASE WHEN t BETWEEN 7 AND 30 THEN 2.0 ELSE 1.0 END AS w
    FROM ranked
    WHERE t <= 36
),
-- gather the weighted sums that are required for the regression coefficients
stats AS (
    SELECT
        product_id,
        SUM(w)              AS sw,
        SUM(w * t)          AS swx,
        SUM(w * qty)        AS swy,
        SUM(w * t * t)      AS swx2,
        SUM(w * t * qty)    AS swxy
    FROM weighted
    GROUP BY product_id
),
-- calculate weighted-least-squares slope (b) and intercept (a)
coeff AS (
    SELECT
        product_id,
        (sw*swxy - swx*swy)               / (sw*swx2 - swx*swx)  AS b,
        (swy - ((sw*swxy - swx*swy) / (sw*swx2 - swx*swx))*swx) / sw AS a
    FROM stats
),
-- forecast every month in 2018 (time-steps 25-36), then total them
product_forecast AS (
    SELECT
        c.product_id,
        SUM(c.a + c.b * m.t) AS annual_forecast_2018
    FROM coeff c
    CROSS JOIN months_2018 m
    GROUP BY c.product_id
),
-- final answer: average of the two product forecasts
answer AS (
    SELECT AVG(annual_forecast_2018) AS avg_forecast_2018
    FROM product_forecast
)
SELECT ROUND(avg_forecast_2018, 4) AS avg_forecast_2018
FROM answer;