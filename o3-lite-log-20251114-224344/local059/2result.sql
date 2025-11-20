WITH sales_2021 AS (
    /* total quantity sold per product in calendar year 2021 */
    SELECT 
        p.division,
        s.product_code,
        SUM(s.sold_quantity) AS total_qty
    FROM hardware_fact_sales_monthly AS s
    JOIN hardware_dim_product      AS p
         ON s.product_code = p.product_code
    WHERE s.date BETWEEN '2021-01-01' AND '2021-12-31'
    GROUP BY p.division, s.product_code
),
ranked AS (
    /* rank products within each division by total quantity sold */
    SELECT
        division,
        product_code,
        total_qty,
        ROW_NUMBER() OVER (PARTITION BY division
                           ORDER BY total_qty DESC) AS rn
    FROM sales_2021
),
top_three AS (
    /* keep only the top-3 products per division */
    SELECT
        division,
        product_code,
        total_qty
    FROM ranked
    WHERE rn <= 3
)
SELECT
    division,
    AVG(total_qty) AS avg_quantity_sold
FROM top_three
GROUP BY division
ORDER BY division;