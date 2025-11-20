WITH orders_filtered AS (   -- Facebook-sourced, complete orders created Aug-2022‒Nov-2023
    SELECT
        o."order_id",
        o."user_id",
        o."delivered_at"
    FROM THELOOK_ECOMMERCE.THELOOK_ECOMMERCE."ORDERS" AS o
    JOIN THELOOK_ECOMMERCE.THELOOK_ECOMMERCE."USERS"  AS u
          ON o."user_id" = u."id"
    WHERE o."status" = 'Complete'
      AND u."traffic_source" = 'Facebook'
      AND TO_DATE( TO_TIMESTAMP_LTZ( o."created_at", 6 ) )
            BETWEEN '2022-08-01' AND '2023-11-30'
      AND o."delivered_at" IS NOT NULL
),
profit_per_month AS (       -- monthly profit = Σ(sale_price − cost) by delivery month
    SELECT
        DATE_TRUNC(
            'month',
            TO_TIMESTAMP_LTZ( f."delivered_at", 6 )
        )                                   AS "delivery_month",
        SUM( oi."sale_price" - ii."cost" )  AS "profit"
    FROM  orders_filtered AS f
    JOIN  THELOOK_ECOMMERCE.THELOOK_ECOMMERCE."ORDER_ITEMS"     AS oi
          ON oi."order_id" = f."order_id"
    JOIN  THELOOK_ECOMMERCE.THELOOK_ECOMMERCE."INVENTORY_ITEMS" AS ii
          ON ii."id" = oi."inventory_item_id"
    GROUP BY 1
),
mom_calc AS (                -- compute month-over-month change
    SELECT
        "delivery_month",
        "profit",
        "profit"
          - LAG( "profit" ) OVER ( ORDER BY "delivery_month" )
          AS "mom_increase"
    FROM   profit_per_month
)
--  Top 5 months with the largest MoM profit increase
SELECT
    TO_CHAR( "delivery_month", 'YYYY-MM' ) AS "month",
    ROUND( "profit", 4 )                   AS "profit",
    ROUND( "mom_increase", 4 )             AS "month_over_month_increase"
FROM   mom_calc
WHERE  "delivery_month" BETWEEN '2022-08-01' AND '2023-11-30'
ORDER  BY "month_over_month_increase" DESC
LIMIT 5;