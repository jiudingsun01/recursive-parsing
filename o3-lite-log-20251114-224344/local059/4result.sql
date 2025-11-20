WITH sales_2021 AS (
    /* total quantity sold per product during calendar year 2021 */
    SELECT
        product_code,
        SUM(sold_quantity) AS total_quantity
    FROM hardware_fact_sales_monthly
    WHERE date >= '2021-01-01'
      AND date <  '2022-01-01'
    GROUP BY product_code
),
product_sales AS (
    /* attach division information to each product */
    SELECT
        p.division,
        s.product_code,
        s.total_quantity
    FROM sales_2021 AS s
    JOIN hardware_dim_product AS p
      ON s.product_code = p.product_code
),
ranked AS (
    /* rank products in every division by quantity sold */
    SELECT
        division,
        product_code,
        total_quantity,
        ROW_NUMBER() OVER (
            PARTITION BY division
            ORDER BY total_quantity DESC
        ) AS rn
    FROM product_sales
),
top3 AS (
    /* keep only the top-3 best-selling products in each division */
    SELECT
        division,
        total_quantity
    FROM ranked
    WHERE rn <= 3
)
/* overall average quantity sold among those top-3 products */
SELECT
    division,
    ROUND(AVG(total_quantity), 4) AS avg_quantity_sold_top3
FROM top3
GROUP BY division
ORDER BY division;