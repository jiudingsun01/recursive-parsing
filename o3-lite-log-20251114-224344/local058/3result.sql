WITH prod_counts AS (
    /* count the number of distinct products sold per segment per fiscal year */
    SELECT
        p.segment,
        f.fiscal_year,
        COUNT(DISTINCT f.product_code) AS unique_products
    FROM hardware_fact_sales_monthly AS f
    JOIN hardware_dim_product        AS p
      ON p.product_code = f.product_code
    WHERE f.fiscal_year IN (2020, 2021)
    GROUP BY p.segment, f.fiscal_year
),
pivot AS (
    /* pivot the yearly counts into 2020 and 2021 columns */
    SELECT
        segment,
        SUM(CASE WHEN fiscal_year = 2020 THEN unique_products ELSE 0 END) AS products_2020,
        SUM(CASE WHEN fiscal_year = 2021 THEN unique_products ELSE 0 END) AS products_2021
    FROM prod_counts
    GROUP BY segment
),
calc AS (
    /* calculate percentage increase from 2020 to 2021 */
    SELECT
        segment,
        products_2020,
        products_2021,
        CASE
            WHEN products_2020 = 0 THEN NULL             -- avoid division by zero
            ELSE (CAST(products_2021 - products_2020 AS REAL) / products_2020) * 100
        END AS pct_increase
    FROM pivot
)
SELECT
    segment,
    products_2020 AS unique_products_2020
FROM calc
WHERE products_2020 > 0                    -- keep segments that existed in 2020
ORDER BY pct_increase DESC;                -- highest % increase first