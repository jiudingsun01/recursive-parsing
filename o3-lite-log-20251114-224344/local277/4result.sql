WITH numbered_months AS (           -- number the months for each product
    SELECT  product_id,
            qty,
            ROW_NUMBER() OVER (PARTITION BY product_id ORDER BY mth) AS rn
    FROM    monthly_sales
    WHERE   product_id IN (4160, 7790)
      AND   mth >= '2016-01-01'                 -- first month in the 36-month window
      AND   mth <  '2019-01-01'                 -- last month in the 36-month window
),
seasonal_window AS (                -- keep only time-steps 7 … 30 for seasonality
    SELECT  product_id,
            qty
    FROM    numbered_months
    WHERE   rn BETWEEN 7 AND 30
),
avg_monthly AS (                     -- average monthly sales within the window
    SELECT  product_id,
            AVG(qty) AS avg_monthly_qty
    FROM    seasonal_window
    GROUP BY product_id
)
SELECT  product_id,
        ROUND(avg_monthly_qty * 12, 4) AS avg_forecasted_annual_sales_2018
FROM    avg_monthly;