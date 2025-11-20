WITH
/* 1.  daily toy-item sales in the training period */
daily_toy_sales AS (
    SELECT
        DATE(o.order_purchase_timestamp)                  AS sale_date,
        COUNT(*)                                          AS items_sold
    FROM "order_items"        oi
    JOIN "products"           p   ON p.product_id = oi.product_id
    JOIN "product_category_name_translation" pct
              ON pct.product_category_name = p.product_category_name
    JOIN "orders"             o   ON o.order_id = oi.order_id
    WHERE pct.product_category_name_english = 'toys'
      AND DATE(o.order_purchase_timestamp) BETWEEN '2017-01-01' AND '2018-08-29'
    GROUP BY sale_date
),
/* 2.  complete calendar for the training window */
training_dates(date) AS (
    WITH RECURSIVE c(d) AS (
        VALUES('2017-01-01')
        UNION ALL
        SELECT DATE(d,'+1 day') FROM c WHERE d < '2018-08-29'
    )
    SELECT d FROM c
),
/* 3.  time series with zeros for missing days */
training_series AS (
    SELECT
        td.date,
        COALESCE(dts.items_sold,0)                        AS sales,
        CAST(julianday(td.date) - julianday('2017-01-01') AS INTEGER)  AS idx
    FROM training_dates td
    LEFT JOIN daily_toy_sales dts ON dts.sale_date = td.date
),
/* 4.  simple linear-regression coefficients */
regression_sums AS (
    SELECT
        COUNT(*)                 AS n,
        SUM(idx)                 AS sum_x,
        SUM(sales)               AS sum_y,
        SUM(idx*idx)             AS sum_x2,
        SUM(idx*sales)           AS sum_xy
    FROM training_series
),
coefficients AS (
    SELECT
        (1.0*n*sum_xy - sum_x*sum_y) /
        (1.0*n*sum_x2 - sum_x*sum_x)                       AS slope,
        (sum_y - ((1.0*n*sum_xy - sum_x*sum_y) /
         (1.0*n*sum_x2 - sum_x*sum_x))*sum_x) / n          AS intercept
    FROM regression_sums
),
/* 5.  prediction calendar covering every day needed for the 5-day windows */
prediction_calendar(date) AS (
    WITH RECURSIVE pc(d) AS (
        VALUES('2018-12-03')                                   -- two days before 5 Dec
        UNION ALL
        SELECT DATE(d,'+1 day') FROM pc WHERE d < '2018-12-10' -- two days after 8 Dec
    )
    SELECT d FROM pc
),
/* 6.  predicted toy sales for each of those dates */
predicted_sales AS (
    SELECT
        pc.date,
        coef.intercept + coef.slope *
        (julianday(pc.date) - julianday('2017-01-01'))      AS predicted
    FROM prediction_calendar pc
    CROSS JOIN coefficients  coef
),
/* 7.  target dates whose symmetric 5-day moving averages we need */
target_dates(date) AS (
    VALUES ('2018-12-05'),
           ('2018-12-06'),
           ('2018-12-07'),
           ('2018-12-08')
),
/* 8.  5-day symmetric moving average for each target date */
moving_averages AS (
    SELECT
        td.date                                            AS target_date,
        AVG(ps.predicted)                                  AS mov_avg
    FROM target_dates     td
    JOIN predicted_sales  ps
      ON ps.date BETWEEN DATE(td.date,'-2 day') AND DATE(td.date,'+2 day')
    GROUP BY td.date
)
/* 9.  required result: sum of the four 5-day moving averages */
SELECT ROUND(SUM(mov_avg),4) AS sum_of_5day_moving_averages
FROM   moving_averages;