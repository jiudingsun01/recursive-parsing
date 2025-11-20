WITH
/* 1. all products that belong to the english category “toys”                */
"toy_products" AS (
    SELECT  p."product_id"
    FROM    "products"                        AS p
    JOIN    "product_category_name_translation" AS t
            ON t."product_category_name" = p."product_category_name"
    WHERE   LOWER(t."product_category_name_english") = 'toys'
),
/* 2. order-items that are toys                                               */
"toy_items" AS (
    SELECT  oi."order_id",
            oi."price"
    FROM    "order_items"  AS oi
    JOIN    "toy_products" AS tp
            ON tp."product_id" = oi."product_id"
),
/* 3. orders in the training interval                                         */
"toy_orders" AS (
    SELECT  o."order_id",
            date(o."order_purchase_timestamp") AS sale_date
    FROM    "orders" AS o
    WHERE   o."order_purchase_timestamp" BETWEEN '2017-01-01' AND '2018-08-29 23:59:59'
),
/* 4. raw daily toy sales in the training interval                            */
"daily_sales_raw" AS (
    SELECT  to1.sale_date,
            SUM(ti."price") AS daily_sales
    FROM    "toy_orders"  AS to1
    JOIN    "toy_items"   AS ti
            ON ti."order_id" = to1."order_id"
    GROUP BY to1.sale_date
),
/* 5. calendar of every day in the training interval                          */
"calendar" AS (
    WITH RECURSIVE dates(d) AS (
        VALUES('2017-01-01')
        UNION ALL
        SELECT date(d,'+1 day')
        FROM   dates
        WHERE  d < '2018-08-29'
    )
    SELECT d AS sale_date FROM dates
),
/* 6. complete daily series, filling missing days with zero sales             */
"daily_sales" AS (
    SELECT  c.sale_date,
            COALESCE(r.daily_sales,0.0) AS daily_sales
    FROM    calendar c
    LEFT JOIN daily_sales_raw r
           ON r.sale_date = c.sale_date
),
/* 7. prepare data for linear regression y = a + b*x                          */
"reg_prep" AS (
    SELECT
        CAST(julianday(sale_date) - julianday('2017-01-01') AS REAL) AS x,
        daily_sales                                                   AS y
    FROM daily_sales
),
/* 8. compute regression coefficients                                         */
"reg_stats" AS (
    SELECT
        COUNT(*)                      AS n,
        SUM(x)                        AS sum_x,
        SUM(y)                        AS sum_y,
        SUM(x*y)                      AS sum_xy,
        SUM(x*x)                      AS sum_xx
    FROM   reg_prep
),
"coeff" AS (
    SELECT
        (n*sum_xy - sum_x*sum_y) /
        (n*sum_xx - sum_x*sum_x)                       AS slope,
        (sum_y - ((n*sum_xy - sum_x*sum_y) /
                  (n*sum_xx - sum_x*sum_x))*sum_x)/n   AS intercept
    FROM   reg_stats
),
/* 9. future dates we need predictions for (Dec 3 – Dec 10 2018)              */
"future_dates" AS (
    WITH RECURSIVE fd(d) AS (
        VALUES('2018-12-03')
        UNION ALL
        SELECT date(d,'+1 day')
        FROM   fd
        WHERE  d < '2018-12-10'
    )
    SELECT d AS sale_date FROM fd
),
/* 10. predicted toy sales for each future date                               */
"predictions" AS (
    SELECT  fd.sale_date,
            c.intercept + c.slope * (julianday(fd.sale_date) - julianday('2017-01-01')) 
              AS predicted_sales
    FROM    future_dates fd
    CROSS JOIN coeff c
),
/* 11. 5-day symmetric moving average centred on each target day              */
"sma_5day" AS (
    SELECT  tgt.sale_date                 AS target_date,
            AVG(neigh.predicted_sales)    AS sma_5
    FROM    predictions AS tgt
    JOIN    predictions AS neigh
      ON    julianday(neigh.sale_date)
            BETWEEN julianday(tgt.sale_date,'-2 day')
                AND julianday(tgt.sale_date,'+2 day')
    GROUP BY tgt.sale_date
    HAVING  tgt.sale_date BETWEEN '2018-12-05' AND '2018-12-08'
),
/* 12. sum of the four requested 5-day moving averages                        */
"final_sum" AS (
    SELECT SUM(sma_5) AS sum_of_four_sma
    FROM   sma_5day
)
SELECT sum_of_four_sma
FROM   final_sum;