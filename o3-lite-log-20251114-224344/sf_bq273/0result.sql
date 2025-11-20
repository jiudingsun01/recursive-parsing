WITH orders_filtered AS (   -- 1. Facebook-sourced, completed orders created in the required window
    SELECT
        o."order_id",
        o."delivered_at"
    FROM THELOOK_ECOMMERCE.THELOOK_ECOMMERCE."ORDERS"  o
    JOIN THELOOK_ECOMMERCE.THELOOK_ECOMMERCE."USERS"   u
          ON o."user_id" = u."id"
    WHERE o."status" = 'Complete'
      AND u."traffic_source" = 'Facebook'
      AND o."created_at" IS NOT NULL
      AND o."delivered_at" IS NOT NULL
      AND TO_DATE(TO_TIMESTAMP_LTZ(o."created_at" / 1000000)) 
          BETWEEN '2022-08-01' AND '2023-11-30'
), 
item_profit AS (            -- 2. Profit per order_id
    SELECT 
        oi."order_id",
        SUM(oi."sale_price" - ii."cost") AS profit
    FROM THELOOK_ECOMMERCE.THELOOK_ECOMMERCE."ORDER_ITEMS"     oi
    JOIN THELOOK_ECOMMERCE.THELOOK_ECOMMERCE."INVENTORY_ITEMS" ii
          ON oi."inventory_item_id" = ii."id"
    GROUP BY oi."order_id"
), 
order_profit AS (           -- 3. Attach delivery month to each order’s profit
    SELECT 
        DATE_TRUNC('month', TO_TIMESTAMP_LTZ(oflt."delivered_at" / 1000000)) AS delivery_month,
        ip.profit
    FROM orders_filtered                            oflt
    JOIN item_profit                                ip
          ON oflt."order_id" = ip."order_id"
    WHERE DATE_TRUNC('month', TO_TIMESTAMP_LTZ(oflt."delivered_at" / 1000000))
          BETWEEN '2022-08-01' AND '2023-11-01'
), 
monthly_profit AS (         -- 4. Total profit per delivery month
    SELECT 
        delivery_month,
        SUM(profit) AS month_profit
    FROM order_profit
    GROUP BY delivery_month
), 
month_changes AS (          -- 5. Calculate month-over-month profit change
    SELECT 
        delivery_month,
        month_profit,
        LAG(month_profit) OVER (ORDER BY delivery_month) AS prev_month_profit,
        month_profit - LAG(month_profit) OVER (ORDER BY delivery_month) AS profit_increase
    FROM monthly_profit
)
-- 6. Top 5 months with largest positive MoM profit increases
SELECT 
    TO_CHAR(delivery_month, 'YYYY-MM')          AS delivery_month,
    ROUND(month_profit, 4)                      AS current_month_profit,
    ROUND(prev_month_profit, 4)                 AS previous_month_profit,
    ROUND(profit_increase, 4)                   AS profit_increase
FROM month_changes
WHERE profit_increase IS NOT NULL
ORDER BY profit_increase DESC
LIMIT 5;