WITH RECURSIVE
    -- 1. toy categories (english name contains “toy”)
    toy_cats AS (
        SELECT product_category_name
        FROM product_category_name_translation
        WHERE LOWER(product_category_name_english) LIKE '%toy%'
    ),
    -- 2. daily toy sales (revenue) between 2017-01-01 and 2018-08-29
    daily_sales AS (
        SELECT
            DATE(SUBSTR(o.order_purchase_timestamp, 1, 10)) AS ds,
            SUM(oi.price)                                   AS sales
        FROM orders o
        JOIN order_items oi USING(order_id)
        JOIN products p        ON p.product_id = oi.product_id
        JOIN toy_cats tc       ON tc.product_category_name = p.product_category_name
        WHERE DATE(SUBSTR(o.order_purchase_timestamp, 1, 10))
              BETWEEN '2017-01-01' AND '2018-08-29'
        GROUP BY ds
    ),
    -- 3. give each day an integer index starting at 0 on 2017-01-01
    indexed AS (
        SELECT
            ds,
            sales,
            (JULIANDAY(ds) - JULIANDAY('2017-01-01')) AS x
        FROM daily_sales
    ),
    -- 4. regression summary statistics
    stats AS (
        SELECT
            COUNT(*)         AS n,
            SUM(x)           AS sum_x,
            SUM(sales)       AS sum_y,
            SUM(x * x)       AS sum_xx,
            SUM(x * sales)   AS sum_xy
        FROM indexed
    ),
    -- 5. slope and intercept
    coeffs AS (
        SELECT
            ((n * sum_xy - sum_x * sum_y) / (n * sum_xx - sum_x * sum_x))                 AS slope,
            ((sum_y * sum_xx - sum_x * sum_xy) / (n * sum_xx - sum_x * sum_x))            AS intercept
        FROM stats
    ),
    -- 6. generate dates from 2018-12-03 to 2018-12-10 (needed for 5-day windows)
    dates(dt) AS (
        SELECT DATE('2018-12-03')
        UNION ALL
        SELECT DATE(dt, '+1 day') FROM dates WHERE dt < DATE('2018-12-10')
    ),
    -- 7. predicted toy sales for those dates
    preds AS (
        SELECT
            dt,
            intercept + slope * (JULIANDAY(dt) - JULIANDAY('2017-01-01')) AS pred_sales
        FROM dates
        CROSS JOIN coeffs
    ),
    -- 8. 5-day symmetric moving averages on the predicted series
    mov_avg AS (
        SELECT
            p1.dt,
            (SELECT AVG(p2.pred_sales)
               FROM preds p2
               WHERE JULIANDAY(p2.dt)
                     BETWEEN JULIANDAY(p1.dt, '-2 day') AND JULIANDAY(p1.dt, '+2 day')
            ) AS ma5
        FROM preds p1
    )
-- 9. sum of the 5-day moving averages for 2018-12-05 to 2018-12-08
SELECT ROUND(SUM(ma5), 4) AS sum_of_5day_moving_averages
FROM mov_avg
WHERE dt BETWEEN '2018-12-05' AND '2018-12-08';