WITH base AS (
    /* 1.  Pull every completed order item that
          – belongs to a user whose traffic_source = 'Facebook'
          – was created between 1-Aug-2022 and 30-Nov-2023
          – has actually been delivered
          For each line compute its profit = sale_price – cost
    */
    SELECT
        DATE_TRUNC(
            'month',
            TO_DATE(TO_TIMESTAMP_NTZ(oi."delivered_at" / 1000000))
        )                                             AS delivery_month,
        (oi."sale_price" - ii."cost")                 AS profit
    FROM THELOOK_ECOMMERCE.THELOOK_ECOMMERCE.ORDER_ITEMS       AS oi
    JOIN THELOOK_ECOMMERCE.THELOOK_ECOMMERCE.ORDERS            AS o
          ON o."order_id" = oi."order_id"
    JOIN THELOOK_ECOMMERCE.THELOOK_ECOMMERCE.USERS             AS u
          ON u."id" = o."user_id"
    JOIN THELOOK_ECOMMERCE.THELOOK_ECOMMERCE.INVENTORY_ITEMS   AS ii
          ON ii."id" = oi."inventory_item_id"
    WHERE oi."status" = 'Complete'
      AND u."traffic_source" = 'Facebook'
      AND TO_DATE(TO_TIMESTAMP_NTZ(o."created_at" / 1000000))
            BETWEEN '2022-08-01' AND '2023-11-30'
      AND oi."delivered_at" IS NOT NULL
), monthly_profit AS (
    /* 2. Aggregate profit by delivery month */
    SELECT
        delivery_month,
        SUM(profit) AS profit
    FROM base
    GROUP BY delivery_month
), growth AS (
    /* 3. Calculate month-over-month profit change */
    SELECT
        delivery_month,
        profit,
        LAG(profit) OVER (ORDER BY delivery_month)            AS prev_month_profit,
        profit - LAG(profit) OVER (ORDER BY delivery_month)   AS month_over_month_increase
    FROM monthly_profit
)
-- 4. Pick the 5 biggest positive month-over-month increases
SELECT
    TO_CHAR(delivery_month, 'YYYY-MM')        AS delivery_month,
    ROUND(profit, 4)                          AS profit,
    ROUND(prev_month_profit, 4)               AS previous_month_profit,
    ROUND(month_over_month_increase, 4)       AS month_over_month_increase
FROM growth
WHERE delivery_month BETWEEN '2022-08-01' AND '2023-11-30'
ORDER BY month_over_month_increase DESC
LIMIT 5;