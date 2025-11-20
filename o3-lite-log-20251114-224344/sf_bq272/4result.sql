/*  Top-3 most profitable products per month
    (Jan-2019 ‑ Aug-2022, completed / non-returned orders only)  */

WITH valid_order_items AS (
    SELECT
        oi."sale_price",
        oi."created_at",
        oi."product_id",
        oi."inventory_item_id",
        p."name"                                     AS product_name,
        ii."cost"
    FROM THELOOK_ECOMMERCE.THELOOK_ECOMMERCE."ORDER_ITEMS"        oi
    INNER JOIN THELOOK_ECOMMERCE.THELOOK_ECOMMERCE."ORDERS"       o
            ON oi."order_id" = o."order_id"
    INNER JOIN THELOOK_ECOMMERCE.THELOOK_ECOMMERCE."INVENTORY_ITEMS" ii
            ON oi."inventory_item_id" = ii."id"
    INNER JOIN THELOOK_ECOMMERCE.THELOOK_ECOMMERCE."PRODUCTS"     p
            ON oi."product_id" = p."id"
    /*  Exclude cancelled / returned orders and items  */
    WHERE   (o."status" IS NULL OR UPPER(o."status") NOT IN ('CANCELLED'))
        AND o."returned_at" IS NULL
        AND (oi."status" IS NULL OR UPPER(oi."status") NOT IN ('CANCELLED'))
        AND oi."returned_at" IS NULL
        /*  Keep data between Jan-2019 and Aug-2022 (inclusive)  */
        AND DATE_TRUNC(
                'month',
                TO_TIMESTAMP_NTZ(oi."created_at" / 1000000)
            ) BETWEEN '2019-01-01'::date AND '2022-08-01'::date
),
monthly_profit AS (
    SELECT
        DATE_TRUNC(
            'month',
            TO_TIMESTAMP_NTZ("created_at" / 1000000)
        )                                           AS month_start,
        product_name,
        SUM("sale_price")                           AS total_revenue,
        SUM("cost")                                 AS total_cost,
        SUM("sale_price") - SUM("cost")             AS profit
    FROM valid_order_items
    GROUP BY month_start, product_name
),
ranked_profit AS (
    SELECT
        month_start,
        product_name,
        profit,
        RANK() OVER (PARTITION BY month_start
                     ORDER BY profit DESC)          AS rnk
    FROM monthly_profit
)
SELECT
    month_start          AS "month",
    product_name         AS "product_name",
    ROUND(profit, 4)     AS "profit"
FROM ranked_profit
WHERE rnk <= 3
ORDER BY month_start, rnk;