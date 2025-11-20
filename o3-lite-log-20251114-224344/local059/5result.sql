WITH sales_2021 AS (
    /* 1.  Keep only the rows that occurred in calendar year 2021 */
    SELECT
        product_code,
        sold_quantity
    FROM hardware_fact_sales_monthly
    WHERE substr(date,1,4) = '2021'
),
product_totals AS (
    /* 2.  Aggregate total quantity sold per product and attach its division */
    SELECT
        p.division,
        s.product_code,
        SUM(s.sold_quantity) AS total_qty
    FROM sales_2021 s
    JOIN hardware_dim_product p
      ON p.product_code = s.product_code
    GROUP BY p.division, s.product_code
),
ranked_products AS (
    /* 3.  Rank the products inside every division by total quantity sold */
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
top_three AS (
    /* 4.  Keep only the top-3 products in each division */
    SELECT division, total_qty
    FROM ranked_products
    WHERE rn <= 3
)
/* 5.  Compute the average quantity sold of the top-3 products for each division */
SELECT
    division,
    ROUND(AVG(total_qty),4) AS avg_top_3_quantity_sold
FROM top_three
GROUP BY division
ORDER BY division;