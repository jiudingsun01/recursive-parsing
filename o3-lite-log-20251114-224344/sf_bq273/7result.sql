WITH orders_filtered AS (
    /* 1.  Facebook-sourced, completed orders created Aug-2022 – Nov-2023 and with a delivery date */
    SELECT
        o."order_id",
        o."user_id",
        TO_DATE( TO_TIMESTAMP(o."created_at"/1000000) )       AS created_dt,
        TO_DATE( TO_TIMESTAMP(o."delivered_at"/1000000) )     AS delivered_dt
    FROM THELOOK_ECOMMERCE.THELOOK_ECOMMERCE."ORDERS"  o
    JOIN THELOOK_ECOMMERCE.THELOOK_ECOMMERCE."USERS"   u
          ON o."user_id" = u."id"
    WHERE o."status" = 'Complete'
      AND u."traffic_source" = 'Facebook'
      AND o."delivered_at" IS NOT NULL
      AND TO_DATE( TO_TIMESTAMP(o."created_at"/1000000) )
            BETWEEN '2022-08-01' AND '2023-11-30'
), month_profit AS (
    /* 2.  Profit (sales – cost) per delivery month */
    SELECT
        TO_CHAR(delivered_dt, 'YYYY-MM')                            AS delivery_month,
        SUM(oi."sale_price" - ii."cost")                            AS profit
    FROM orders_filtered f
    JOIN THELOOK_ECOMMERCE.THELOOK_ECOMMERCE."ORDER_ITEMS"    oi
          ON f."order_id" = oi."order_id"
    JOIN THELOOK_ECOMMERCE.THELOOK_ECOMMERCE."INVENTORY_ITEMS" ii
          ON oi."inventory_item_id" = ii."id"
    WHERE oi."status" = 'Complete'
    GROUP BY delivery_month
), profit_with_change AS (
    /* 3.  Month-over-month profit change */
    SELECT
        delivery_month,
        profit,
        LAG(profit) OVER (ORDER BY delivery_month)                          AS prev_profit,
        profit - LAG(profit) OVER (ORDER BY delivery_month)                 AS profit_increase
    FROM month_profit
)
SELECT
    delivery_month,
    ROUND(profit_increase, 4) AS profit_increase
FROM profit_with_change
WHERE profit_increase IS NOT NULL
ORDER BY profit_increase DESC
LIMIT 5;