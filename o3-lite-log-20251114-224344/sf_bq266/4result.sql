WITH sales_2020 AS (
    /* 1.  All product sales that occurred in 2020                            */
    SELECT
        DATE_TRUNC('month', TO_TIMESTAMP("ORDER_ITEMS"."created_at"/1000000))  AS "sale_month",
        "ORDER_ITEMS"."product_id",
        "PRODUCTS"."name"                                                     AS "product_name",
        "PRODUCTS"."retail_price",
        "PRODUCTS"."cost",
        ("PRODUCTS"."retail_price" - "PRODUCTS"."cost")                       AS "profit"
    FROM THELOOK_ECOMMERCE.THELOOK_ECOMMERCE."ORDER_ITEMS"  AS "ORDER_ITEMS"
    JOIN THELOOK_ECOMMERCE.THELOOK_ECOMMERCE."PRODUCTS"      AS "PRODUCTS"
          ON "ORDER_ITEMS"."product_id" = "PRODUCTS"."id"
    WHERE TO_TIMESTAMP("ORDER_ITEMS"."created_at"/1000000) >= '2020-01-01'
      AND TO_TIMESTAMP("ORDER_ITEMS"."created_at"/1000000) <  '2021-01-01'
),

min_profit_per_month AS (
    /* 2.  Lowest profit (retail − cost) attained by any product each month   */
    SELECT
        "sale_month",
        MIN("profit") AS "min_profit"
    FROM sales_2020
    GROUP BY "sale_month"
)

SELECT
    TO_CHAR(s."sale_month", 'YYYY-MM')  AS "month",
    s."product_name",
    ROUND(s."profit", 4)                AS "profit_difference"
FROM sales_2020               AS s
JOIN min_profit_per_month     AS m
  ON  s."sale_month" = m."sale_month"
  AND s."profit"     = m."min_profit"
ORDER BY
    s."sale_month";   -- chronological order