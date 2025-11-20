WITH
/* 1.  Identify every product that belongs to the “toy” line                    */
"toy_products" AS (
    SELECT DISTINCT "product_id"
    FROM   "products" AS p
           LEFT JOIN "product_category_name_translation" AS t
                  ON p."product_category_name" = t."product_category_name"
    WHERE  p."product_category_name" = 'brinquedos'                /* original PT name  */
       OR  t."product_category_name_english" = 'toys'              /* translated name  */
),

/* 2.  Historical daily toy sales between 2017-01-01 and 2018-08-29             */
"training_sales" AS (
    SELECT DATE(o."order_purchase_timestamp")          AS sale_date,
           COUNT(*)                                    AS daily_units
    FROM   "order_items"  AS oi
           JOIN "orders" AS o   ON o."order_id" = oi."order_id"
    WHERE  oi."product_id" IN (SELECT "product_id" FROM "toy_products")
      AND  o."order_purchase_timestamp" >= '2017-01-01'
      AND  o."order_purchase_timestamp" <  '2018-08-30'            -- up to 2018-08-29
    GROUP  BY DATE(o."order_purchase_timestamp")
),

/* 3.  Regression parameters (slope & intercept)                                */
"reg_parms" AS (
    SELECT
        COUNT(*)                                                AS n,
        SUM(julianday(sale_date) - julianday('2017-01-01'))     AS sum_x,
        SUM(daily_units)                                        AS sum_y,
        SUM( (julianday(sale_date) - julianday('2017-01-01')) *
             daily_units )                                      AS sum_xy,
        SUM( (julianday(sale_date) - julianday('2017-01-01')) *
             (julianday(sale_date) - julianday('2017-01-01')) ) AS sum_x2
    FROM   "training_sales"
),
"slope_intercept" AS (
    SELECT
        1.0 * (n*sum_xy - sum_x*sum_y) /
              (n*sum_x2 - sum_x*sum_x)           AS slope,
        1.0 * (sum_y - ((n*sum_xy - sum_x*sum_y) /
              (n*sum_x2 - sum_x*sum_x))*sum_x)/n AS intercept
    FROM   "reg_parms"
),

/* 4.  Calendar of days we must predict (Dec-03 to Dec-10, 2018)                */
"pred_days" AS (
    SELECT DATE('2018-12-03') AS dt
    UNION ALL
    SELECT DATE(dt,'+1 day')
    FROM   "pred_days"
    WHERE  dt < DATE('2018-12-10')
),

/* 5.  Predicted toy sales for each of those dates                              */
"predicted_sales" AS (
    SELECT
        dt                                                    AS pred_date,
        (s.slope * (julianday(dt) - julianday('2017-01-01')) +
         s.intercept)                                         AS predicted_qty
    FROM   "pred_days" p
           CROSS JOIN "slope_intercept" s
),

/* 6.  5-day symmetric moving average for the four target days (Dec-05-08)      */
"symmetric_ma" AS (
    SELECT
        center.pred_date,
        (
          SELECT AVG(neigh.predicted_qty)
          FROM   "predicted_sales" AS neigh
          WHERE  neigh.pred_date BETWEEN DATE(center.pred_date,'-2 day')
                                     AND     DATE(center.pred_date,'+2 day')
        ) AS ma_5
    FROM   "predicted_sales" AS center
    WHERE  center.pred_date BETWEEN '2018-12-05' AND '2018-12-08'
)

/* 7.  Sum of those four moving averages                                        */
SELECT ROUND(SUM(ma_5),4) AS sum_of_4_symmetric_moving_averages
FROM   "symmetric_ma";