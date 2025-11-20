WITH sales_2020 AS (
    SELECT 
        dp.segment,
        COUNT(DISTINCT fs.product_code) AS products_2020
    FROM hardware_fact_sales_monthly AS fs
    JOIN hardware_dim_product AS dp
          ON fs.product_code = dp.product_code
    WHERE fs.fiscal_year = 2020
    GROUP BY dp.segment
),
sales_2021 AS (
    SELECT 
        dp.segment,
        COUNT(DISTINCT fs.product_code) AS products_2021
    FROM hardware_fact_sales_monthly AS fs
    JOIN hardware_dim_product AS dp
          ON fs.product_code = dp.product_code
    WHERE fs.fiscal_year = 2021
    GROUP BY dp.segment
),
combined AS (
    SELECT
        s20.segment,
        s20.products_2020,
        COALESCE(s21.products_2021, 0) AS products_2021
    FROM sales_2020 AS s20
    LEFT JOIN sales_2021 AS s21
           ON s20.segment = s21.segment
)
SELECT
    segment,
    products_2020 AS unique_product_count_2020,
    ROUND(
        (products_2021 - products_2020) * 100.0 / products_2020,
        4
    ) AS percentage_increase
FROM combined
WHERE products_2020 > 0
ORDER BY percentage_increase DESC;