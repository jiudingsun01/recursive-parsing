WITH yearly_counts AS (
    -- count distinct products sold per segment for 2020 & 2021
    SELECT
        p.segment,
        f.fiscal_year,
        COUNT(DISTINCT f.product_code) AS unique_products
    FROM hardware_fact_sales_monthly AS f
    JOIN hardware_dim_product       AS p
      ON f.product_code = p.product_code
    WHERE f.fiscal_year IN (2020, 2021)
    GROUP BY p.segment, f.fiscal_year
),
pivot AS (
    -- pivot the yearly counts into separate 2020 and 2021 columns
    SELECT
        segment,
        MAX(CASE WHEN fiscal_year = 2020 THEN unique_products END) AS products_2020,
        MAX(CASE WHEN fiscal_year = 2021 THEN unique_products END) AS products_2021
    FROM yearly_counts
    GROUP BY segment
),
calc_growth AS (
    -- calculate percentage increase from 2020 to 2021
    SELECT
        segment,
        COALESCE(products_2020, 0) AS products_2020,
        COALESCE(products_2021, 0) AS products_2021,
        CASE
            WHEN products_2020 > 0
            THEN ( (COALESCE(products_2021, 0) - products_2020) * 100.0 ) / products_2020
            ELSE NULL
        END AS pct_increase
    FROM pivot
)
-- final result: segment & 2020 unique-product count, ordered by highest % increase
SELECT
    segment,
    products_2020 AS unique_product_count_2020
FROM calc_growth
WHERE products_2020 > 0          -- ensure we had products in 2020
ORDER BY pct_increase DESC;