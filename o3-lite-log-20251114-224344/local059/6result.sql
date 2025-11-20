WITH sales_2021 AS (          -- total quantity sold per product in calendar year 2021
    SELECT
        product_code,
        SUM(sold_quantity) AS total_qty
    FROM hardware_fact_sales_monthly
    WHERE date BETWEEN '2021-01-01' AND '2021-12-31'
    GROUP BY product_code
),
prod_division AS (            -- attach division information
    SELECT
        p.division,
        s.product_code,
        s.total_qty
    FROM sales_2021 s
    JOIN hardware_dim_product p
      ON p.product_code = s.product_code
),
ranked AS (                   -- rank products within each division by total quantity sold
    SELECT
        division,
        product_code,
        total_qty,
        ROW_NUMBER() OVER (PARTITION BY division ORDER BY total_qty DESC) AS rn
    FROM prod_division
),
top3 AS (                     -- keep only the top 3 products per division
    SELECT
        division,
        total_qty
    FROM ranked
    WHERE rn <= 3
)
SELECT                         -- compute the average quantity sold of those top 3 products
    division,
    AVG(total_qty) AS avg_quantity_sold_top3
FROM top3
GROUP BY division
ORDER BY division;