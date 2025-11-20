WITH sales_2020 AS (
    SELECT DISTINCT p.segment,
           s.product_code
    FROM hardware_fact_sales_monthly AS s
    JOIN hardware_dim_product  AS p
      ON s.product_code = p.product_code
    WHERE s.fiscal_year = 2020
),
sales_2021 AS (
    SELECT DISTINCT p.segment,
           s.product_code
    FROM hardware_fact_sales_monthly AS s
    JOIN hardware_dim_product  AS p
      ON s.product_code = p.product_code
    WHERE s.fiscal_year = 2021
),
cnt_2020 AS (
    SELECT
        segment,
        COUNT(DISTINCT product_code) AS products_2020
    FROM sales_2020
    GROUP BY segment
),
cnt_2021 AS (
    SELECT
        segment,
        COUNT(DISTINCT product_code) AS products_2021
    FROM sales_2021
    GROUP BY segment
),
combined AS (
    SELECT
        c20.segment,
        c20.products_2020,
        COALESCE(c21.products_2021, 0) AS products_2021,
        (COALESCE(c21.products_2021, 0) - c20.products_2020) * 100.0 / c20.products_2020 AS pct_increase
    FROM cnt_2020 AS c20
    LEFT JOIN cnt_2021 AS c21
      ON c20.segment = c21.segment
)
SELECT
    segment,
    products_2020
FROM combined
ORDER BY pct_increase DESC;