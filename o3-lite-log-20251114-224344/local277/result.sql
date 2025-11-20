WITH RECURSIVE
sales AS (         /* 1. First 36 months starting Jan-2016 for the two products */
    SELECT
        product_id,
        mth,
        qty,
        ROW_NUMBER() OVER (PARTITION BY product_id ORDER BY mth) AS t
    FROM   monthly_sales
    WHERE  product_id IN (4160, 7790)
      AND  mth >= '2016-01-01'
      AND  mth <  '2019-01-01'            -- Jan-16 … Dec-18  (36 months)
),
training AS (      /* 2. Seasonality-adjusted slice: months 7 … 30 */
    SELECT *
    FROM   sales
    WHERE  t BETWEEN 7 AND 30             -- Jul-16 … Jun-18
),
stats AS (         /* 3. Aggregates for (unweighted) linear regression */
    SELECT
        product_id,
        COUNT(*)            AS n,
        SUM(t * qty)        AS sum_tq,
        SUM(t)              AS sum_t,
        SUM(qty)            AS sum_q,
        SUM(t * t)          AS sum_t2
    FROM   training
    GROUP  BY product_id
),
coeffs AS (        /* 4. Regression coefficients: y = a + b·t */
    SELECT
        product_id,
        (1.0 * n * sum_tq - 1.0 * sum_t * sum_q) /
        (1.0 * n * sum_t2 - 1.0 * sum_t * sum_t)                  AS b,
        (sum_q - ((1.0 * n * sum_tq - 1.0 * sum_t * sum_q) /
                  (1.0 * n * sum_t2 - 1.0 * sum_t * sum_t) ) *
                  sum_t) / n                                       AS a
    FROM stats
),
months(t) AS (     /* 5. Generate time-steps 25 … 36  (Jan-18 … Dec-18) */
    SELECT 25
    UNION ALL
    SELECT t + 1 FROM months WHERE t < 36
),
forecast AS (      /* 6. Monthly forecasts for 2018 */
    SELECT
        c.product_id,
        m.t,
        (c.a + c.b * m.t) AS pred_qty
    FROM   coeffs c
    JOIN   months m
),
annual_totals AS ( /* 7. Aggregate to annual predicted quantity */
    SELECT
        product_id,
        SUM(pred_qty) AS annual_predicted_qty
    FROM   forecast
    GROUP  BY product_id
)
/* 8. Average of the two products’ 2018 forecasts */
SELECT
    ROUND(AVG(annual_predicted_qty), 4) AS avg_forecasted_annual_sales_2018
FROM   annual_totals;