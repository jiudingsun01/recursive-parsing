WITH base AS (
    /* 1. take the two products and give every month a running time-step t,
          starting with t = 1 for 2016-01 */
    SELECT
        product_id,
        mth,
        qty,
        ROW_NUMBER() OVER (PARTITION BY product_id ORDER BY mth)               AS t
    FROM monthly_sales
    WHERE product_id IN (4160, 7790)
),
first36 AS (
    /* 2. keep only the first 36 monthly data-points (Jan-2016 .. Dec-2018) */
    SELECT *
    FROM   base
    WHERE  t <= 36
),
wdata AS (
    /* 3. apply the seasonality weight: 1 for t = 7 .. 30, otherwise 0        */
    SELECT
        product_id,
        t,
        qty,
        CASE WHEN t BETWEEN 7 AND 30 THEN 1 ELSE 0 END AS w
    FROM first36
),
agg AS (
    /* 4. prepare the weighted aggregates needed for a weighted least-squares
          (simple linear) regression                                         */
    SELECT
        product_id,
        SUM(w)                 AS S,
        SUM(w * t)             AS SumX,
        SUM(w * qty)           AS SumY,
        SUM(w * t * t)         AS SumXX,
        SUM(w * t * qty)       AS SumXY
    FROM wdata
    GROUP BY product_id
),
params AS (
    /* 5. regression coefficients (intercept & slope)                         */
    SELECT
        product_id,
        (S * SumXY - SumX * SumY) * 1.0
        / (S * SumXX - SumX * SumX)                 AS slope,
        (SumY - ((S * SumXY - SumX * SumY) * 1.0
                  / (S * SumXX - SumX * SumX)) * SumX) * 1.0 / S
                                                  AS intercept
    FROM agg
),
forecast_months AS (
    /* 6. forecast the quantities for the 12 months of 2018 (t = 25-36)       */
    SELECT
        p.product_id,
        m.t,
        p.intercept + p.slope * m.t              AS forecast_qty
    FROM params p
    CROSS JOIN (
        SELECT 25 AS t UNION ALL SELECT 26 UNION ALL SELECT 27 UNION ALL
        SELECT 28 UNION ALL SELECT 29 UNION ALL SELECT 30 UNION ALL
        SELECT 31 UNION ALL SELECT 32 UNION ALL SELECT 33 UNION ALL
        SELECT 34 UNION ALL SELECT 35 UNION ALL SELECT 36
    ) m
),
annual AS (
    /* 7. annual total forecast for each product                              */
    SELECT  product_id,
            SUM(forecast_qty)  AS annual_qty
    FROM    forecast_months
    GROUP BY product_id
)
/* 8. finally: the average of the two annual forecasts                        */
SELECT ROUND(AVG(annual_qty), 4) AS avg_forecast_annual_qty_2018
FROM   annual;