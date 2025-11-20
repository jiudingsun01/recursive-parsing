WITH order_items_profit AS (
    -- 1.  Facebook-sourced, completed orders created Aug-2022 ‑ Nov-2023
    SELECT
        O."order_id",
        TO_TIMESTAMP_NTZ(O."created_at"  / 1000000) AS order_created_ts,
        TO_TIMESTAMP_NTZ(O."delivered_at" / 1000000) AS delivered_ts,
        OI."sale_price",
        II."cost"
    FROM THELOOK_ECOMMERCE.THELOOK_ECOMMERCE."ORDERS"        AS O
    JOIN THELOOK_ECOMMERCE.THELOOK_ECOMMERCE."ORDER_ITEMS"    AS OI
          ON O."order_id" = OI."order_id"
    JOIN THELOOK_ECOMMERCE.THELOOK_ECOMMERCE."INVENTORY_ITEMS" AS II
          ON OI."inventory_item_id" = II."id"
    JOIN THELOOK_ECOMMERCE.THELOOK_ECOMMERCE."USERS"          AS U
          ON O."user_id" = U."id"
    WHERE  O."status" = 'Complete'
      AND  U."traffic_source" = 'Facebook'
      AND  TO_TIMESTAMP_NTZ(O."created_at" / 1000000) >= DATE '2022-08-01'
      AND  TO_TIMESTAMP_NTZ(O."created_at" / 1000000) <  DATE '2023-12-01'
), 
monthly_profit AS (
    -- 2.  Profit (sales – cost) by delivered month
    SELECT
        DATE_TRUNC('month', delivered_ts)                         AS "month",
        SUM(COALESCE("sale_price",0) - COALESCE("cost",0))        AS "profit"
    FROM order_items_profit
    WHERE delivered_ts IS NOT NULL
    GROUP BY 1
), 
profit_changes AS (
    -- 3.  Month-over-month profit change
    SELECT
        "month",
        "profit",
        LAG("profit")  OVER (ORDER BY "month")                    AS "prev_profit",
        "profit" - LAG("profit") OVER (ORDER BY "month")          AS "profit_increase"
    FROM monthly_profit
)
-- 4.  Top 5 months with largest positive increases
SELECT 
    TO_CHAR("month", 'YYYY-MM')        AS "MONTH",
    ROUND("profit",        4)          AS "PROFIT",
    ROUND("prev_profit",   4)          AS "PREVIOUS_MONTH_PROFIT",
    ROUND("profit_increase",4)         AS "PROFIT_INCREASE"
FROM   profit_changes
WHERE  "profit_increase" IS NOT NULL
ORDER BY "profit_increase" DESC
LIMIT 5;