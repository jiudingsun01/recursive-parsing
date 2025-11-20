WITH distinct_sales AS (
    -- keep one row per product per fiscal year to avoid double-counting
    SELECT DISTINCT 
           product_code,
           fiscal_year
    FROM hardware_fact_sales_monthly
),
-- unique products sold per segment in 2020
sales_2020 AS (
    SELECT 
        hdp.segment,
        COUNT(*) AS unique_products_2020
    FROM distinct_sales ds
    JOIN hardware_dim_product hdp
      ON hdp.product_code = ds.product_code
    WHERE ds.fiscal_year = 2020
    GROUP BY hdp.segment
),
-- unique products sold per segment in 2021
sales_2021 AS (
    SELECT 
        hdp.segment,
        COUNT(*) AS unique_products_2021
    FROM distinct_sales ds
    JOIN hardware_dim_product hdp
      ON hdp.product_code = ds.product_code
    WHERE ds.fiscal_year = 2021
    GROUP BY hdp.segment
),
-- combine both years and calculate percentage increase
combined AS (
    SELECT 
        s20.segment,
        s20.unique_products_2020,
        COALESCE(s21.unique_products_2021, 0) AS unique_products_2021
    FROM sales_2020 AS s20
    LEFT JOIN sales_2021 AS s21
           ON s20.segment = s21.segment
),
metrics AS (
    SELECT
        segment,
        unique_products_2020,
        -- percentage increase from 2020 to 2021
        ((unique_products_2021 - unique_products_2020) * 1.0 / unique_products_2020) * 100 AS pct_increase
    FROM combined
    WHERE unique_products_2020 > 0
)
SELECT
    segment,
    unique_products_2020
FROM metrics
ORDER BY pct_increase DESC;