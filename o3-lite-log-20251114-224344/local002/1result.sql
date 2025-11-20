WITH
-- 1. Toy category in English
toy_cat AS (
    SELECT product_category_name
    FROM product_category_name_translation
    WHERE lower(product_category_name_english) = 'toys'
),
-- 2. Daily toy sales between 2017-01-01 and 2018-08-29
toy_sales AS (
    SELECT 
        DATE(o.order_purchase_timestamp)           AS sale_date,
        COUNT(*)                                   AS sales
    FROM order_items  oi
    JOIN orders       o ON o.order_id  = oi.order_id
    JOIN products     p ON p.product_id = oi.product_id
    WHERE p.product_category_name IN (SELECT product_category_name
                                      FROM toy_cat)
      AND DATE(o.order_purchase_timestamp) BETWEEN '2017-01-01' AND '2018-08-29'
    GROUP BY sale_date
),
-- 3. Regression statistics
reg_stats AS (
    SELECT
        COUNT(*)                                                             AS n,
        SUM(JULIANDAY(sale_date) - JULIANDAY('2017-01-01'))                 AS sum_x,
        SUM(sales)                                                          AS sum_y,
        SUM((JULIANDAY(sale_date) - JULIANDAY('2017-01-01')) * sales)       AS sum_xy,
        SUM((JULIANDAY(sale_date) - JULIANDAY('2017-01-01')) *
            (JULIANDAY(sale_date) - JULIANDAY('2017-01-01')))              AS sum_x2
    FROM toy_sales
),
-- 4. Slope & intercept of simple linear regression
coeff AS (
    SELECT
        (n * sum_xy - sum_x * sum_y) * 1.0 / (n * sum_x2 - sum_x * sum_x)           AS slope,
        (sum_y - ((n * sum_xy - sum_x * sum_y) * 1.0 / (n * sum_x2 - sum_x * sum_x))
         * sum_x) / n                                                               AS intercept
    FROM reg_stats
),
-- 5. Prediction dates: 2018-12-03 … 2018-12-10 (need ±2-day window)
pred_dates AS (
    WITH RECURSIVE d(i, dte) AS (
        SELECT 0, DATE('2018-12-03')
        UNION ALL
        SELECT i + 1, DATE(dte, '+1 day')
        FROM d
        WHERE i < 7
    )
    SELECT dte AS pred_date FROM d
),
-- 6. Predicted toy sales for each future date
predictions AS (
    SELECT
        pred_date,
        intercept + slope * (JULIANDAY(pred_date) - JULIANDAY('2017-01-01')) AS predicted_sales
    FROM pred_dates, coeff
),
-- 7. 5-day symmetric moving average centred on each prediction date
moving_avg AS (
    SELECT
        p1.pred_date,
        AVG(p2.predicted_sales) AS mov_avg
    FROM predictions p1
    JOIN predictions p2
      ON JULIANDAY(p2.pred_date) BETWEEN JULIANDAY(p1.pred_date, '-2 day')
                                    AND JULIANDAY(p1.pred_date, '+2 day')
    GROUP BY p1.pred_date
),
-- 8. Moving averages for 5-8 Dec 2018
target_days AS (
    SELECT mov_avg
    FROM moving_avg
    WHERE pred_date BETWEEN '2018-12-05' AND '2018-12-08'
)
-- 9. Sum of the four 5-day moving averages
SELECT ROUND(SUM(mov_avg), 4) AS sum_5day_moving_averages
FROM   target_days;