WITH yearly_sales AS (
    /* total quantity sold per product in calendar year 2021 */
    SELECT
        p.division,
        s.product_code,
        SUM(s.sold_quantity) AS total_quantity
    FROM hardware_fact_sales_monthly AS s
    JOIN hardware_dim_product       AS p
      ON s.product_code = p.product_code
    WHERE s.date >= '2021-01-01'
      AND s.date <  '2022-01-01'          -- calendar year 2021
    GROUP BY p.division, s.product_code
),

ranked_products AS (
    /* rank products within each division by total quantity sold */
    SELECT
        division,
        product_code,
        total_quantity,
        ROW_NUMBER() OVER (PARTITION BY division
                           ORDER BY total_quantity DESC) AS rn
    FROM yearly_sales
),

top_three AS (
    /* keep only the top-three products per division */
    SELECT
        division,
        total_quantity
    FROM ranked_products
    WHERE rn <= 3
)

SELECT
    division,
    ROUND(AVG(total_quantity), 4) AS avg_quantity_top3
FROM top_three
GROUP BY division
ORDER BY division;