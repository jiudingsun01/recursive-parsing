WITH toy_sales_daily AS (
    /* 1. Daily quantity of toy items sold from 2017-01-01 to 2018-08-29 */
    SELECT
        DATE(o.order_purchase_timestamp)          AS dt,
        COUNT(*)                                  AS qty
    FROM "order_items"           AS oi
    JOIN "orders"                AS o ON o.order_id = oi.order_id
    JOIN "products"              AS p ON p.product_id = oi.product_id
    JOIN "product_category_name_translation" AS t
         ON t.product_category_name = p.product_category_name
    WHERE t.product_category_name_english = 'toys'
      AND DATE(o.order_purchase_timestamp) BETWEEN '2017-01-01' AND '2018-08-29'
    GROUP BY dt
),
/* 2. Regression statistics */
stats AS (
    SELECT
        COUNT(*)                                          AS n,
        SUM(JULIANDAY(dt))                                AS sumx,
        SUM(qty)                                          AS sumy,
        SUM(JULIANDAY(dt) * JULIANDAY(dt))                AS sumx2,
        SUM(JULIANDAY(dt) * qty)                          AS sumxy
    FROM toy_sales_daily
),
/* 3. Regression coefficients: slope and intercept */
coeff AS (
    SELECT
        (1.0 * (n*sumxy - sumx*sumy)) / (n*sumx2 - sumx*sumx)          AS slope,
        (1.0 * sumy)/n -                                               
        ( (1.0 * (n*sumxy - sumx*sumy)) / (n*sumx2 - sumx*sumx) ) *   
        (1.0 * sumx)/n                                                 AS intercept
    FROM stats
),
/* 4. Dates to predict (need Dec-03 to Dec-10 for 5-day windows) */
pred_dates(date_str) AS (
    VALUES
      ('2018-12-03'),
      ('2018-12-04'),
      ('2018-12-05'),
      ('2018-12-06'),
      ('2018-12-07'),
      ('2018-12-08'),
      ('2018-12-09'),
      ('2018-12-10')
),
/* 5. Predicted toy sales for each required date */
predicted AS (
    SELECT
        date_str,
        intercept + slope * JULIANDAY(date_str)    AS predicted_qty
    FROM pred_dates, coeff
),
/* 6. 5-day symmetric moving averages for Dec-05 to Dec-08 */
moving_avg AS (
    SELECT
        p1.date_str                        AS target_date,
        AVG(p2.predicted_qty)              AS moving_avg_5
    FROM predicted AS p1
    JOIN predicted AS p2
      ON JULIANDAY(p2.date_str)
         BETWEEN JULIANDAY(p1.date_str) - 2
             AND JULIANDAY(p1.date_str) + 2
    WHERE p1.date_str BETWEEN '2018-12-05' AND '2018-12-08'
    GROUP BY p1.date_str
)
/* 7. Sum of the four 5-day moving averages */
SELECT 
    SUM(moving_avg_5) AS sum_of_5day_moving_averages
FROM moving_avg;