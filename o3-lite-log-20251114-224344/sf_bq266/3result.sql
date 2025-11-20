WITH sales_2020 AS (
    /* 1.  All order items that were actually sold (“Complete”) in 2020,
          joined to their product details so we can calculate product-level profit.
          The raw timestamps are stored in micro-seconds, therefore divide by 1 000 000
          before converting with TO_TIMESTAMP.                                      */
    SELECT
        DATE_TRUNC('month', TO_TIMESTAMP(oi."created_at" / 1000000))      AS sales_month,
        p."id"                                                           AS product_id,
        p."name"                                                         AS product_name,
        (p."retail_price" - p."cost")                                    AS profit
    FROM THELOOK_ECOMMERCE.THELOOK_ECOMMERCE."ORDER_ITEMS"  oi
    JOIN THELOOK_ECOMMERCE.THELOOK_ECOMMERCE."PRODUCTS"     p
          ON oi."product_id" = p."id"
    WHERE oi."status" = 'Complete'
      AND YEAR(TO_TIMESTAMP(oi."created_at" / 1000000)) = 2020
),
/* 2.  For every month, find the minimum profit among products that had at least
       one sale in that month.                                                   */
min_profit_per_month AS (
    SELECT
        sales_month,
        MIN(profit) AS min_profit
    FROM sales_2020
    GROUP BY sales_month
)
/* 3.  Pick the product(s) whose profit equals that minimum for each month,
       list month and product name in chronological order.                       */
SELECT
    TO_CHAR(s.sales_month, 'YYYY-MM') AS "month",
    s.product_name                    AS "product_name",
    ROUND(s.profit, 4)                AS "profit"
FROM sales_2020           AS s
JOIN min_profit_per_month AS m
  ON  s.sales_month = m.sales_month
  AND s.profit       = m.min_profit
ORDER BY s.sales_month, s.product_name;