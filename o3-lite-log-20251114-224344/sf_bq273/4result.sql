WITH filtered_orders AS (
    /* 1.  Facebook-sourced orders that were created between Aug-2022 and Nov-2023
          and reached the “Complete” status (thus have a delivered_at timestamp)  */
    SELECT 
        o."order_id",
        DATE_TRUNC(
            'month',
            TO_DATE( TO_TIMESTAMP_NTZ( CAST(o."delivered_at" AS BIGINT), 6) )
        )                                                       AS delivery_month
    FROM THELOOK_ECOMMERCE.THELOOK_ECOMMERCE."ORDERS"  o
    JOIN THELOOK_ECOMMERCE.THELOOK_ECOMMERCE."USERS"   u
          ON o."user_id" = u."id"
    WHERE  o."status" = 'Complete'
      AND  u."traffic_source" = 'Facebook'
      AND  TO_DATE( TO_TIMESTAMP_NTZ( o."created_at", 6) )
              BETWEEN '2022-08-01' AND '2023-11-30'
      AND  o."delivered_at" IS NOT NULL
), profits_by_month AS (
    /* 2.  Compute profit (sale_price – cost) per delivered month                */
    SELECT
        fo.delivery_month,
        SUM(oi."sale_price" - ii."cost") AS monthly_profit
    FROM filtered_orders                           fo
    JOIN THELOOK_ECOMMERCE.THELOOK_ECOMMERCE."ORDER_ITEMS"     oi
          ON fo."order_id" = oi."order_id"
         AND oi."status" = 'Complete'
    JOIN THELOOK_ECOMMERCE.THELOOK_ECOMMERCE."INVENTORY_ITEMS" ii
          ON oi."inventory_item_id" = ii."id"
    GROUP BY fo.delivery_month
), full_month_series AS (
    /* 3.  Build complete list of months Aug-2022 … Nov-2023 so that
           months with zero profit are kept                                         */
    SELECT
        DATE_TRUNC(
            'month',
            DATEADD(month, seq4(), DATE '2022-08-01')
        ) AS delivery_month
    FROM TABLE(GENERATOR(ROWCOUNT => 16))   -- 16 months from 2022-08 to 2023-11
), monthly_profit AS (
    /* 4.  Combine month series with actual profits, defaulting missing to 0      */
    SELECT
        fms.delivery_month,
        COALESCE(pbm.monthly_profit, 0) AS monthly_profit
    FROM full_month_series fms
    LEFT JOIN profits_by_month pbm
           ON fms.delivery_month = pbm.delivery_month
), month_over_month AS (
    /* 5.  Calculate month-over-month (MoM) profit change                         */
    SELECT
        delivery_month,
        monthly_profit,
        LAG(monthly_profit) OVER (ORDER BY delivery_month)              AS prev_month_profit,
        monthly_profit
        - LAG(monthly_profit) OVER (ORDER BY delivery_month)            AS profit_increase
    FROM monthly_profit
)
SELECT
    TO_CHAR(delivery_month, 'YYYY-MM')                AS "MONTH",
    ROUND(monthly_profit,        4)                   AS "PROFIT",
    ROUND(prev_month_profit,     4)                   AS "PREV_MONTH_PROFIT",
    ROUND(profit_increase,       4)                   AS "MONTH_OVER_MONTH_INCREASE"
FROM month_over_month
WHERE profit_increase IS NOT NULL
ORDER BY profit_increase DESC
LIMIT 5;