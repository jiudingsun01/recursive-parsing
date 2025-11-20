WITH sales_2021 AS (
    -- sales records within the calendar year 2021, with their division
    SELECT
        s."date",
        s."product_code",
        s."sold_quantity",
        p."division"
    FROM "hardware_fact_sales_monthly" AS s
    JOIN "hardware_dim_product"  AS p
          ON s."product_code" = p."product_code"
    WHERE s."date" >= '2021-01-01'
      AND s."date" <= '2021-12-31'
),
product_totals AS (
    -- total quantity sold per product within each division during 2021
    SELECT
        division,
        product_code,
        SUM(sold_quantity) AS total_qty
    FROM sales_2021
    GROUP BY division, product_code
),
ranked_products AS (
    -- rank products by total quantity within each division
    SELECT
        division,
        product_code,
        total_qty,
        ROW_NUMBER() OVER (
            PARTITION BY division
            ORDER BY total_qty DESC
        ) AS rn
    FROM product_totals
),
top_3_products AS (
    -- keep only the top-three best-selling products in each division
    SELECT
        division,
        product_code
    FROM ranked_products
    WHERE rn <= 3
)
-- overall average quantity sold for the selected products, by division
SELECT
    s.division,
    ROUND(AVG(s.sold_quantity), 4) AS avg_quantity_sold
FROM sales_2021 AS s
JOIN top_3_products AS t
      ON  s.division      = t.division
      AND s.product_code  = t.product_code
GROUP BY s.division
ORDER BY s.division;