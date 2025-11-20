WITH sales_2020 AS (   -- every item that was actually sold in 2020
    SELECT
        ii."product_id",
        DATE_TRUNC('month', TO_TIMESTAMP_NTZ(ii."sold_at"/1000000)) AS month_start
    FROM THELOOK_ECOMMERCE.THELOOK_ECOMMERCE."INVENTORY_ITEMS" AS ii
    WHERE ii."sold_at" IS NOT NULL
      AND EXTRACT(year FROM TO_TIMESTAMP_NTZ(ii."sold_at"/1000000)) = 2020
), 

product_profit AS (   -- attach product details & calculate profit
    SELECT
        s.month_start,
        p."id"                     AS product_id,
        p."name",
        (p."retail_price" - p."cost") AS profit
    FROM sales_2020              AS s
    JOIN THELOOK_ECOMMERCE.THELOOK_ECOMMERCE."PRODUCTS" AS p
      ON s."product_id" = p."id"
    GROUP BY                     -- deduplicate product-month pairs
        s.month_start,
        p."id",
        p."name",
        p."retail_price",
        p."cost"
),

min_profit_per_month AS (       -- find the lowest profit in each month
    SELECT
        month_start,
        MIN(profit) AS min_profit
    FROM product_profit
    GROUP BY month_start
)

SELECT
    TO_CHAR(pp.month_start, 'YYYY-MM') AS "month",
    pp."name"                          AS "product_name",
    ROUND(pp.profit, 4)                AS "profit"
FROM min_profit_per_month mp
JOIN product_profit    pp
  ON pp.month_start = mp.month_start
 AND pp.profit       = mp.min_profit
ORDER BY
    pp.month_start;