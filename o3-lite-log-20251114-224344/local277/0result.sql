WITH
-- the products we have to forecast
prod_list(product_id) AS (
    VALUES (4160),
           (7790)
),

-- bring in the first 36 monthly observations (Jan-2016 … Dec-2018)
sales AS (
    SELECT  ms.product_id,
            ms.mth,
            ms.qty,
            ROW_NUMBER() OVER (PARTITION BY ms.product_id
                               ORDER BY ms.mth)                          AS t,          -- time step 1-36
            CAST(strftime('%m', ms.mth) AS INTEGER)                      AS mon         -- month number 1-12
    FROM    monthly_sales AS ms
    JOIN    prod_list      AS p  ON p.product_id = ms.product_id
    WHERE   ms.mth BETWEEN '2016-01-01' AND '2018-12-31'
),

/* ------------------------------------------------------------------ */
/* 1. Seasonality factors – built from time-steps 7 … 30              */
season_src AS (
    SELECT  product_id,
            mon,
            AVG(qty)                           AS avg_qty
    FROM    sales
    WHERE   t BETWEEN 7 AND 30
    GROUP BY product_id, mon
),
overall AS (
    SELECT  product_id,
            AVG(qty)                           AS overall_avg
    FROM    sales
    WHERE   t BETWEEN 7 AND 30
    GROUP BY product_id
),
season_factor AS (
    SELECT  s.product_id,
            s.mon,
            s.avg_qty / o.overall_avg          AS factor
    FROM    season_src AS s
    JOIN    overall     AS o USING (product_id)
),

/* ------------------------------------------------------------------ */
/* 2. Ordinary least–squares regression (first 36 months)             */
reg AS (
    SELECT  product_id,
            COUNT(*)               AS n,
            SUM(t)                 AS sum_t,
            SUM(t*t)               AS sum_t2,
            SUM(qty)               AS sum_q,
            SUM(t*qty)             AS sum_tq
    FROM    sales
    WHERE   t <= 36
    GROUP BY product_id
),
coeff AS (
    SELECT  product_id,
            (n*sum_tq - sum_t*sum_q) * 1.0
            / (n*sum_t2 - sum_t*sum_t)        AS slope,
            (sum_q - ((n*sum_tq - sum_t*sum_q)*1.0
                     /(n*sum_t2 - sum_t*sum_t))*sum_t/n)  AS intercept
    FROM    reg
),

/* ------------------------------------------------------------------ */
/* 3. Generate the 2018 time-steps (t = 25 … 36)                      */
forecast_months(t) AS (
    SELECT 25
    UNION ALL
    SELECT t+1 FROM forecast_months WHERE t < 36
),

/* ------------------------------------------------------------------ */
/* 4. Build monthly forecasts with seasonal adjustment                */
forecast AS (
    SELECT  c.product_id,
            fm.t,
            (c.intercept + c.slope * fm.t) *
            COALESCE(sf.factor,1.0)            AS forecast_qty
    FROM        coeff            AS c
    JOIN        forecast_months  AS fm
    LEFT JOIN   season_factor    AS sf
           ON   sf.product_id = c.product_id
          AND   sf.mon = ((fm.t - 1) % 12) + 1
),

/* ------------------------------------------------------------------ */
/* 5. Annual forecast per product and overall average                 */
annual_forecast AS (
    SELECT  product_id,
            SUM(forecast_qty)    AS annual_qty
    FROM    forecast
    GROUP BY product_id
)
SELECT  ROUND(AVG(annual_qty),4)  AS avg_forecast_2018
FROM    annual_forecast;