WITH order_item_profit AS (   -- profit for every order-item
    SELECT
        DATE_TRUNC(
            'month',
            TO_TIMESTAMP_NTZ(o."delivered_at" / 1000000)
        )                                              AS "delivery_month",
        (oi."sale_price" - ii."cost")                 AS "profit"
    FROM THELOOK_ECOMMERCE.THELOOK_ECOMMERCE."ORDERS"          o
    JOIN THELOOK_ECOMMERCE.THELOOK_ECOMMERCE."USERS"           u
          ON o."user_id" = u."id"
    JOIN THELOOK_ECOMMERCE.THELOOK_ECOMMERCE."ORDER_ITEMS"     oi
          ON oi."order_id" = o."order_id"
    JOIN THELOOK_ECOMMERCE.THELOOK_ECOMMERCE."INVENTORY_ITEMS" ii
          ON ii."id" = oi."inventory_item_id"
    WHERE u."traffic_source" = 'Facebook'                 -- Facebook-sourced
      AND o."status" = 'Complete'                         -- completed orders
      AND o."delivered_at" IS NOT NULL                    -- must be delivered
      AND TO_TIMESTAMP_NTZ(o."created_at" / 1000000)      -- order creation window
            BETWEEN '2022-08-01' AND '2023-11-30 23:59:59'
),
monthly_profit AS (        -- profit per delivery month
    SELECT
        "delivery_month",
        ROUND(SUM("profit"), 4) AS "monthly_profit"
    FROM order_item_profit
    GROUP BY "delivery_month"
),
mom_profit AS (            -- month-over-month change
    SELECT
        "delivery_month",
        "monthly_profit",
        LAG("monthly_profit") OVER (ORDER BY "delivery_month")                      AS "prev_month_profit",
        "monthly_profit" - LAG("monthly_profit") OVER (ORDER BY "delivery_month")   AS "profit_increase"
    FROM monthly_profit
    WHERE "delivery_month" BETWEEN '2022-08-01' AND '2023-11-01'   -- Aug-22 to Nov-23
)
SELECT
    TO_CHAR("delivery_month", 'YYYY-MM')       AS "month",
    ROUND("profit_increase", 4)                AS "profit_increase",
    ROUND("prev_month_profit", 4)              AS "previous_month_profit",
    ROUND("monthly_profit", 4)                 AS "current_month_profit"
FROM mom_profit
WHERE "profit_increase" IS NOT NULL            -- need a prior month to compare
ORDER BY "profit_increase" DESC
LIMIT 5;