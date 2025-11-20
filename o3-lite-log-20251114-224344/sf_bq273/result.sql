/*  Top 5 months (Aug-2022 – Nov-2023) with the largest month-over-month
    profit increase for “Complete” order items whose ORDERS were created
    in that date range and whose USERS came from the “Facebook”
    traffic source.  Profit = sale_price – inventory_item_cost.  */

WITH facebook_orders AS (   -- 1. Facebook-sourced orders created in the time window
    SELECT
        o."order_id"
    FROM THELOOK_ECOMMERCE.THELOOK_ECOMMERCE."ORDERS"  o
    JOIN THELOOK_ECOMMERCE.THELOOK_ECOMMERCE."USERS"   u
          ON o."user_id" = u."id"
    WHERE u."traffic_source" = 'Facebook'
      AND TO_DATE( TO_TIMESTAMP_NTZ(o."created_at" / 1000000) )
          BETWEEN '2022-08-01'::DATE AND '2023-11-30'::DATE
),
order_profits AS (          -- 2. Monthly profit (sales – cost) by delivery month
    SELECT
        DATE_TRUNC('month',
                   TO_TIMESTAMP_NTZ(oi."delivered_at" / 1000000)
                  )                          AS delivery_month,
        SUM(oi."sale_price" - ii."cost")    AS monthly_profit
    FROM facebook_orders                fo
    JOIN THELOOK_ECOMMERCE.THELOOK_ECOMMERCE."ORDER_ITEMS"     oi
         ON fo."order_id" = oi."order_id"
    JOIN THELOOK_ECOMMERCE.THELOOK_ECOMMERCE."INVENTORY_ITEMS" ii
         ON oi."inventory_item_id" = ii."id"
    WHERE oi."status" = 'Complete'
      AND oi."delivered_at" IS NOT NULL
    GROUP BY delivery_month
),
mom_profit AS (                -- 3. Compute month-over-month profit change
    SELECT
        delivery_month,
        monthly_profit,
        LAG(monthly_profit) OVER (ORDER BY delivery_month)         AS prev_month_profit,
        monthly_profit - LAG(monthly_profit) OVER (ORDER BY delivery_month)
                                                                  AS profit_increase
    FROM order_profits
    WHERE delivery_month BETWEEN '2022-08-01'::DATE AND '2023-11-30'::DATE
)
SELECT
    TO_CHAR(delivery_month, 'YYYY-MM')          AS "DELIVERY_MONTH",
    ROUND(monthly_profit, 4)                    AS "PROFIT",
    ROUND(prev_month_profit, 4)                 AS "PREV_MONTH_PROFIT",
    ROUND(profit_increase, 4)                   AS "MONTH_OVER_MONTH_INCREASE"
FROM mom_profit
WHERE prev_month_profit IS NOT NULL             -- exclude the first month with no prior comparison
ORDER BY profit_increase DESC
LIMIT 5;