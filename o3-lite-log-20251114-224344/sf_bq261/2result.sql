WITH order_item_details AS (
    /* 1.  Add month, cost and profit for every order item                                    */
    SELECT
        DATE_TRUNC(
            'month',
            TO_TIMESTAMP_NTZ("oi"."created_at" / 1000000)
        )                                                   AS "order_month",
        "oi"."product_id"                                   AS "product_id",
        "p"."name"                                          AS "product_name",
        "p"."cost"                                          AS "unit_cost",
        "oi"."sale_price"                                   AS "sale_price",
        /* profit for a single order-item row */
        ("oi"."sale_price" - "p"."cost")                    AS "profit"
    FROM THELOOK_ECOMMERCE.THELOOK_ECOMMERCE.ORDER_ITEMS    AS "oi"
    JOIN THELOOK_ECOMMERCE.THELOOK_ECOMMERCE.PRODUCTS       AS "p"
          ON "oi"."product_id" = "p"."id"
    /* retain rows that have already occurred before Jan-2024                                  */
    WHERE DATE_TRUNC(
              'month',
              TO_TIMESTAMP_NTZ("oi"."created_at" / 1000000)
          ) < DATE '2024-01-01'
),
monthly_product_profit AS (
    /* 2.  Aggregate totals by month & product                                                 */
    SELECT
        "order_month",
        "product_id",
        "product_name",
        SUM("unit_cost")                       AS "total_cost",
        SUM("profit")                          AS "total_profit"
    FROM order_item_details
    GROUP BY
        "order_month",
        "product_id",
        "product_name"
),
ranked_products AS (
    /* 3.  Rank products inside every month by total profit                                    */
    SELECT
        *,
        RANK() OVER (PARTITION BY "order_month"
                     ORDER BY "total_profit" DESC)  AS "rnk"
    FROM monthly_product_profit
)
SELECT
    TO_CHAR("order_month", 'YYYY-MM')           AS "month",
    "product_name"                              AS "top_product_name",
    ROUND("total_cost",   4)                    AS "total_cost",
    ROUND("total_profit", 4)                    AS "total_profit"
FROM ranked_products
WHERE "rnk" = 1                  -- keep only the top-profit product for each month
ORDER BY "order_month";