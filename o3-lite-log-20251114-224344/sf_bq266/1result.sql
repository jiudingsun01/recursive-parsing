WITH sales_2020 AS (  -- all order items that were actually sold (status = 'Complete') in 2020
    SELECT
        DATE_TRUNC('month', TO_TIMESTAMP("created_at" / 1000000)) AS sale_month,
        "product_id"
    FROM THELOOK_ECOMMERCE.THELOOK_ECOMMERCE.ORDER_ITEMS
    WHERE 
        "status" = 'Complete'
        AND TO_TIMESTAMP("created_at" / 1000000) >= '2020-01-01'
        AND TO_TIMESTAMP("created_at" / 1000000) <  '2021-01-01'
), 
product_profit AS (   -- attach pricing info and calculate profit (retail_price – cost)
    SELECT
        s.sale_month,
        p."name"                                              AS product_name,
        (p."retail_price" - p."cost")                         AS profit
    FROM sales_2020 s
    JOIN THELOOK_ECOMMERCE.THELOOK_ECOMMERCE.PRODUCTS p
      ON p."id" = s."product_id"
    GROUP BY 
        s.sale_month,
        p."name",
        profit
), 
month_min_profit AS (  -- lowest-profit value per month
    SELECT
        sale_month,
        MIN(profit) AS min_profit
    FROM product_profit
    GROUP BY sale_month
)
SELECT
    TO_CHAR(mmp.sale_month, 'YYYY-MM') AS month,
    pp.product_name
FROM month_min_profit      mmp
JOIN product_profit        pp
  ON  pp.sale_month = mmp.sale_month
  AND pp.profit      = mmp.min_profit        -- pick product(s) with the minimum profit
ORDER BY 
    mmp.sale_month, 
    pp.product_name;