WITH product_totals AS (
    /* total quantity sold per product in 2021 (calendar year) */
    SELECT
        p.division,
        s.product_code,
        SUM(s.sold_quantity) AS total_qty
    FROM hardware_fact_sales_monthly AS s
    JOIN hardware_dim_product AS p
      ON s.product_code = p.product_code
    WHERE s.date >= '2021-01-01'
      AND s.date <  '2022-01-01'
    GROUP BY
        p.division,
        s.product_code
),
ranked_products AS (
    /* rank products by total quantity within each division */
    SELECT
        division,
        product_code,
        total_qty,
        RANK() OVER (
            PARTITION BY division
            ORDER BY total_qty DESC
        ) AS rnk
    FROM product_totals
),
top_three AS (
    /* keep only the top-3 products per division */
    SELECT
        division,
        total_qty
    FROM ranked_products
    WHERE rnk <= 3
)
SELECT
    division,
    ROUND(AVG(total_qty), 4) AS avg_quantity_sold
FROM top_three
GROUP BY division;