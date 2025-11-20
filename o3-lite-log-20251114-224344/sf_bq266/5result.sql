--  Products with at least one sale in every month of 2020 that show
--  the lowest profit (retail_price – cost) for that month
WITH sales_2020 AS (
    -- 1.  All inventory items that were sold in 2020, joined to product data
    SELECT
        TO_CHAR(
            DATE_TRUNC(
                'month',
                TO_TIMESTAMP_NTZ("i"."sold_at" / 1000000)          -- convert µs → seconds → timestamp
            ),
            'YYYY-MM'
        )                                   AS "month",
        "p"."name"                          AS "product_name",
        ("p"."retail_price" - "p"."cost")   AS "profit"
    FROM THELOOK_ECOMMERCE.THELOOK_ECOMMERCE."INVENTORY_ITEMS" AS "i"
    JOIN THELOOK_ECOMMERCE.THELOOK_ECOMMERCE."PRODUCTS"        AS "p"
         ON "i"."product_id" = "p"."id"
    WHERE "i"."sold_at" IS NOT NULL
      AND TO_TIMESTAMP_NTZ("i"."sold_at" / 1000000) >= TO_TIMESTAMP_NTZ('2020-01-01')
      AND TO_TIMESTAMP_NTZ("i"."sold_at" / 1000000) <  TO_TIMESTAMP_NTZ('2021-01-01')
), min_profit_per_month AS (
    -- 2.  Lowest profit recorded in each month
    SELECT
        "month",
        MIN("profit") AS "min_profit"
    FROM sales_2020
    GROUP BY "month"
)
-- 3.  Return product name(s) that match the minimum profit of each month
SELECT
    s."month",
    s."product_name",
    ROUND(s."profit", 4) AS "profit_difference"
FROM sales_2020 AS s
JOIN min_profit_per_month AS m
  ON  s."month"  = m."month"
  AND s."profit" = m."min_profit"
ORDER BY TO_DATE(s."month" || '-01') ASC, s."product_name";