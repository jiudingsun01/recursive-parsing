WITH sales_2021 AS (
    /* total quantity sold per product in calendar year 2021 */
    SELECT
        p.division,
        s.product_code,
        SUM(s.sold_quantity) AS total_qty
    FROM hardware_fact_sales_monthly AS s
    JOIN hardware_dim_product      AS p
      ON p.product_code = s.product_code
    WHERE s.date BETWEEN '2021-01-01' AND '2021-12-31'
    GROUP BY p.division, s.product_code
),
ranked_products AS (
    /* rank products within each division by total quantity sold */
    SELECT
        division,
        product_code,
        total_qty,
        ROW_NUMBER() OVER (
            PARTITION BY division
            ORDER BY total_qty DESC
        ) AS rn
    FROM sales_2021
),
top_three AS (
    /* keep only the top-3 products per division */
    SELECT
        division,
        total_qty
    FROM ranked_products
    WHERE rn <= 3
)
SELECT
    division,
    ROUND(AVG(total_qty), 4) AS avg_quantity_sold_top3
FROM top_three
GROUP BY division
ORDER BY division;