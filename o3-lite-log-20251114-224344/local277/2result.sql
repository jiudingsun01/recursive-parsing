WITH ms AS (
    SELECT 
        product_id,
        date(mth)  AS mth_date,
        qty,
        ROW_NUMBER() OVER (
            PARTITION BY product_id 
            ORDER BY date(mth)
        ) AS t                      -- time-step since 2016-01 (t = 1 … 36)
    FROM monthly_sales
    WHERE product_id IN (4160, 7790)
      AND date(mth) >= '2016-01-01'
      AND date(mth) <  '2019-01-01'          -- first 36 months (2016-01 … 2018-12)
),                                                  -- ----------------------------
season_sample AS (                                  -- keep seasonality window
    SELECT * ,
           (t - 6) AS w                            -- weight (1 … 24 for t 7 … 30)
    FROM ms
    WHERE t BETWEEN 7 AND 30                       -- seasonality: steps 7 … 30
),                                                  -- ----------------------------
w_stats AS (                                        -- weighted stats per product
    SELECT
        product_id,
        SUM(w           )         AS sw ,          -- Σ w
        SUM(w*t         )         AS swt,
        SUM(w*qty       )         AS swy,
        SUM(w*t*t       )         AS swtt
    FROM season_sample
    GROUP BY product_id
),                                                  -- ----------------------------
reg AS (                                            -- slope & intercept
    SELECT
        product_id,
        -- slope  b = ( Σw * Σ(w*t*qty) – Σ(w*t) * Σ(w*qty) ) /
        --            ( Σw * Σ(w*t*t)  – (Σ(w*t))² )
        1.0 * (sw * swy - swt * swy) 
            / NULLIF((sw * swtt - swt * swt),0)     AS slope ,
        -- intercept a = ( Σ(w*qty) – b * Σ(w*t) ) / Σw
        (swy - ((1.0 * (sw * swy - swt * swy) 
                  / NULLIF((sw * swtt - swt * swt),0)) * swt)
        ) / sw                                      AS intercept
    FROM w_stats
),                                                  -- ----------------------------
forecast_2018 AS (                                  -- forecast months 25 … 36
    SELECT 
        r.product_id,
        SUM(r.intercept + r.slope * t) AS annual_forecast
    FROM
        reg AS r
    JOIN
        (SELECT 25 AS t UNION ALL SELECT 26 UNION ALL SELECT 27 UNION ALL SELECT 28
         UNION ALL SELECT 29 UNION ALL SELECT 30 UNION ALL SELECT 31 UNION ALL 
         SELECT 32 UNION ALL SELECT 33 UNION ALL SELECT 34 UNION ALL SELECT 35 
         UNION ALL SELECT 36) AS ts
      ON 1=1
    GROUP BY r.product_id
)
SELECT 
    ROUND(AVG(annual_forecast),4) AS avg_forecasted_annual_sales_2018
FROM   forecast_2018;