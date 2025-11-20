WITH RECURSIVE
-- 1. Toy-related product categories (translated to English)
toy_categories AS (
    SELECT product_category_name
    FROM product_category_name_translation
    WHERE product_category_name_english LIKE '%toy%'
),

-- 2. Daily quantity of toy items sold (2017-01-01 … 2018-08-29)
daily_sales AS (
    SELECT
        DATE(o.order_purchase_timestamp) AS dt,
        COUNT(*)                         AS qty
    FROM order_items  oi
    JOIN products     p  ON p.product_id  = oi.product_id
    JOIN toy_categories tc ON tc.product_category_name = p.product_category_name
    JOIN orders       o  ON o.order_id    = oi.order_id
    WHERE DATE(o.order_purchase_timestamp) BETWEEN '2017-01-01' AND '2018-08-29'
    GROUP BY dt
),

-- 3. Build (x,y) pairs where x = days since 2017-01-01, y = quantity
xy AS (
    SELECT
        CAST(julianday(dt) - julianday('2017-01-01') AS REAL) AS x,
        CAST(qty AS REAL)                                   AS y
    FROM daily_sales
),

-- 4. Aggregated sums for linear regression
stats AS (
    SELECT
        COUNT(*)             AS n,
        SUM(x)               AS sum_x,
        SUM(y)               AS sum_y,
        SUM(x*y)             AS sum_xy,
        SUM(x*x)             AS sum_xx
    FROM xy
),

-- 5. Regression parameters: slope (m) and intercept (b)
params AS (
    SELECT
        /* slope */
        CASE
            WHEN (n*sum_xx - sum_x*sum_x) = 0 THEN 0.0
            ELSE ((n*sum_xy - sum_x*sum_y)*1.0) / (n*sum_xx - sum_x*sum_x)
        END                                                             AS m,
        /* intercept */
        CASE
            WHEN n = 0 THEN 0.0
            ELSE (sum_y - (
                    CASE
                        WHEN (n*sum_xx - sum_x*sum_x) = 0 THEN 0.0
                        ELSE ((n*sum_xy - sum_x*sum_y)*1.0) / (n*sum_xx - sum_x*sum_x)
                    END
                ) * sum_x) / n
        END                                                             AS b
    FROM stats
),

-- 6. Generate dates 2018-12-03 … 2018-12-10 (8 days, so a full 5-day window exists for 5-8)
dates(dt) AS (
    SELECT DATE('2018-12-03')
    UNION ALL
    SELECT DATE(dt,'+1 day') FROM dates WHERE dt < '2018-12-10'
),

-- 7. Predicted toy sales for each generated date
predicted AS (
    SELECT
        dt,
        ((julianday(dt) - julianday('2017-01-01')) * p.m + p.b) AS predicted
    FROM dates
    CROSS JOIN params p
),

-- 8. 5-day symmetric moving average of predictions
moving_avg AS (
    SELECT
        dt                                                        AS central_date,
        AVG(predicted) OVER (
            ORDER BY dt
            ROWS BETWEEN 2 PRECEDING AND 2 FOLLOWING
        )                                                         AS ma5
    FROM predicted
)

-- 9. Sum of the four 5-day moving averages for 2018-12-05 … 2018-12-08
SELECT
    ROUND(SUM(ma5), 4) AS sum_of_5day_symmetric_moving_averages
FROM moving_avg
WHERE central_date BETWEEN '2018-12-05' AND '2018-12-08';