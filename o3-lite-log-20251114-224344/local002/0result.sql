WITH RECURSIVE
/* -----------------------------------------------------------------
   1.  Build the calendar of training days (2017-01-01 … 2018-08-29)
------------------------------------------------------------------*/
dates(date) AS (
    SELECT date('2017-01-01')
    UNION ALL
    SELECT date(date,'+1 day')
    FROM   dates
    WHERE  date < '2018-08-29'
),
/* -----------------------------------------------------------------
   2.  Daily toy sales during the training period
------------------------------------------------------------------*/
sales_per_day AS (
    SELECT
        d.date,
        COALESCE(SUM(oi.price),0) AS sales
    FROM          dates                          d
    LEFT JOIN     "orders"                      o  ON date(o.order_purchase_timestamp)=d.date
    LEFT JOIN     "order_items"                 oi ON oi.order_id = o.order_id
    LEFT JOIN     "products"                    p  ON p.product_id = oi.product_id
    LEFT JOIN     "product_category_name_translation" t
                 ON t.product_category_name = p.product_category_name
    WHERE t.product_category_name_english LIKE '%toy%'      -- toy category
    GROUP BY d.date
),
/* -----------------------------------------------------------------
   3.  Regression statistics (simple linear regression y = a + bx)
------------------------------------------------------------------*/
stats AS (
    SELECT
        COUNT(*)                                                          AS n,
        SUM(julianday(date)-julianday('2017-01-01'))                      AS sum_x,
        SUM(sales)                                                        AS sum_y,
        SUM((julianday(date)-julianday('2017-01-01'))*
            (julianday(date)-julianday('2017-01-01')))                    AS sum_x2,
        SUM((julianday(date)-julianday('2017-01-01'))*sales)              AS sum_xy
    FROM sales_per_day
),
coeff AS (
    SELECT
        (n*sum_xy - sum_x*sum_y)/(n*sum_x2 - sum_x*sum_x)                 AS slope,
        (sum_y - ((n*sum_xy - sum_x*sum_y)/(n*sum_x2 - sum_x*sum_x))*sum_x)/n
                                                                           AS intercept
    FROM stats
),
/* -----------------------------------------------------------------
   4.  Dates to be predicted (Dec 3 – Dec 10 2018)
------------------------------------------------------------------*/
prediction_dates(date) AS (
    SELECT date('2018-12-03')
    UNION ALL
    SELECT date(date,'+1 day')
    FROM   prediction_dates
    WHERE  date < '2018-12-10'
),
/* -----------------------------------------------------------------
   5.  Predicted toy sales on those dates
------------------------------------------------------------------*/
predictions AS (
    SELECT
        pd.date,
        c.intercept + c.slope*(julianday(pd.date)-julianday('2017-01-01')) AS predicted_sales
    FROM prediction_dates pd
    CROSS JOIN coeff c
),
/* -----------------------------------------------------------------
   6.  Five-day symmetric moving average centred on each target day
       (Dec 5 – Dec 8 2018)
------------------------------------------------------------------*/
five_day_ma AS (
    SELECT
        centre.date                          AS target_date,
        AVG(neigh.predicted_sales)           AS ma5
    FROM   predictions centre
    JOIN   predictions neigh
           ON julianday(neigh.date) BETWEEN julianday(centre.date,'-2 day')
                                       AND     julianday(centre.date,'+2 day')
    GROUP BY centre.date
    HAVING centre.date BETWEEN '2018-12-05' AND '2018-12-08'
),
/* -----------------------------------------------------------------
   7.  Sum of the four 5-day moving averages
------------------------------------------------------------------*/
result AS (
    SELECT SUM(ma5) AS sum_ma5
    FROM   five_day_ma
)
SELECT ROUND(sum_ma5,4) AS sum_of_four_5_day_moving_averages
FROM   result;