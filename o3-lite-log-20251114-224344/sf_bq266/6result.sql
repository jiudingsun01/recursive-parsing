WITH sales_2020 AS (
    SELECT
        DATE_TRUNC('month', TO_TIMESTAMP("OI"."created_at" / 1000000))          AS "month_start",
        "P"."name"                                                             AS "product_name",
        ("P"."retail_price" - "P"."cost")                                      AS "profit"
    FROM THELOOK_ECOMMERCE.THELOOK_ECOMMERCE."ORDER_ITEMS"  AS "OI"
    JOIN THELOOK_ECOMMERCE.THELOOK_ECOMMERCE."PRODUCTS"     AS "P"
      ON "OI"."product_id" = "P"."id"
    WHERE "OI"."status" = 'Complete'
      AND DATE_PART('year', TO_TIMESTAMP("OI"."created_at" / 1000000)) = 2020
), min_profit_by_month AS (
    SELECT
        "month_start",
        MIN("profit") AS "min_profit"
    FROM sales_2020
    GROUP BY "month_start"
)
SELECT
    TO_CHAR(mp."month_start", 'YYYY-MM')  AS "month",
    s."product_name",
    ROUND(s."profit", 4)                  AS "profit_difference"
FROM min_profit_by_month mp
JOIN sales_2020 s
  ON  s."month_start" = mp."month_start"
  AND s."profit"     = mp."min_profit"
ORDER BY mp."month_start";