WITH RECURSIVE
-- 1. Index the first 36 months of sales for the two products, starting Jan-2016 = idx 1
monthly AS (
    SELECT
        product_id,
        mth,
        qty,
        ROW_NUMBER() OVER (PARTITION BY product_id ORDER BY mth) AS idx
    FROM monthly_sales
    WHERE product_id IN (4160, 7790)
      AND mth >= '2016-01-01'
      AND mth <  DATE('2016-01-01','+36 months')        -- keep only the first 36 monthly records
),
-- 2. Apply seasonality-selection weights: use months 7-30 (weight=1); others ignored (weight=0)
reg_data AS (
    SELECT
        product_id,
        idx,
        qty,
        CASE WHEN idx BETWEEN 7 AND 30 THEN 1.0 ELSE 0.0 END AS w
    FROM monthly
),
-- 3. Aggregate weighted components needed for (weighted) simple linear regression
stats AS (
    SELECT
        product_id,
        SUM(w)                         AS n,
        SUM(w*idx)                     AS sum_x,
        SUM(w*qty)                     AS sum_y,
        SUM(w*idx*idx)                 AS sum_xx,
        SUM(w*idx*qty)                 AS sum_xy
    FROM reg_data
    WHERE w > 0                       -- keep only time-steps 7-30
    GROUP BY product_id
),
-- 4. Compute slope and intercept per product
coeff AS (
    SELECT
        product_id,
        (sum_xy - (sum_x * sum_y) / n) /
        (sum_xx  - (sum_x * sum_x) / n)                           AS slope,
        (sum_y - ((sum_xy - (sum_x * sum_y) / n) /
                 (sum_xx - (sum_x * sum_x) / n)) * sum_x) / n     AS intercept
    FROM stats
),
-- 5. Generate month indices 25-36 (Jan-Dec 2018)
seq(idx) AS (
    SELECT 25
    UNION ALL
    SELECT idx + 1 FROM seq WHERE idx < 36
),
-- 6. Forecast quantities for 2018 (indices 25-36) using the regression line
forecast AS (
    SELECT
        c.product_id,
        s.idx,
        c.intercept + c.slope * s.idx          AS forecast_qty
    FROM coeff c
    CROSS JOIN seq s
),
-- 7. Sum the 12 monthly forecasts to annual totals per product
annual_forecast AS (
    SELECT
        product_id,
        SUM(forecast_qty) AS annual_qty_2018
    FROM forecast
    GROUP BY product_id
)
-- 8. Return the average of the two products’ 2018 forecasts
SELECT 
    ROUND(AVG(annual_qty_2018), 4) AS avg_forecasted_annual_sales_2018
FROM annual_forecast;