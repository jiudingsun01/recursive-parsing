WITH yearwise_unique_products AS (
    SELECT
        dp.segment,
        fs.fiscal_year,
        COUNT(DISTINCT fs.product_code) AS unique_products
    FROM hardware_fact_sales_monthly AS fs
    JOIN hardware_dim_product        AS dp
         ON fs.product_code = dp.product_code
    WHERE fs.fiscal_year IN (2020, 2021)
    GROUP BY dp.segment, fs.fiscal_year
),
pivot_counts AS (
    SELECT
        segment,
        MAX(CASE WHEN fiscal_year = 2020 THEN unique_products END) AS products_2020,
        MAX(CASE WHEN fiscal_year = 2021 THEN unique_products END) AS products_2021
    FROM yearwise_unique_products
    GROUP BY segment
)
SELECT
    segment,
    products_2020
FROM pivot_counts
WHERE products_2020 IS NOT NULL            -- must exist in 2020
  AND products_2020 > 0                    -- avoid divide-by-zero
  AND products_2021 IS NOT NULL            -- need both years to measure growth
ORDER BY
    (products_2021 - products_2020) * 1.0 / products_2020 DESC;  -- highest % increase first