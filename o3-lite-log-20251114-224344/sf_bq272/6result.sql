/*  Top-3 most profitable products per month (Jan-2019 ‑ Aug-2022)                */
/*  Profit = Σ(sale_price) – Σ(cost) for all qualifying order-items in month     */
/*  Qualifying order-items:                                                      */
/*      – Order and order-item status not “Cancelled” or “Returned”              */
/*      – No returned_at populated on either order or order-item                 */

WITH valid_order_items AS (   -- keep only non-cancelled / non-returned rows
    SELECT
        oi."order_id",
        oi."product_id",
        oi."inventory_item_id",
        oi."sale_price",
        oi."created_at"
    FROM THELOOK_ECOMMERCE.THELOOK_ECOMMERCE."ORDER_ITEMS"  oi
    JOIN THELOOK_ECOMMERCE.THELOOK_ECOMMERCE."ORDERS"       o
          ON o."order_id" = oi."order_id"
    WHERE (oi."status"       IS NULL OR oi."status"       NOT IN ('Cancelled','Returned'))
      AND (o ."status"       IS NULL OR o ."status"       NOT IN ('Cancelled','Returned'))
      AND  oi."returned_at"  IS NULL
      AND  o ."returned_at"  IS NULL
      -- date window : 2019-01-01 00:00:00  to  2022-08-31 23:59:59
      AND TO_TIMESTAMP(oi."created_at"/1000000) >= '2019-01-01'
      AND TO_TIMESTAMP(oi."created_at"/1000000) <  '2022-09-01'
), monthly_product_profit AS (   -- aggregate revenue & cost per month-product
    SELECT
        DATE_TRUNC('month', TO_TIMESTAMP(v."created_at"/1000000))         AS order_month,
        p."name"                                                         AS product_name,
        SUM(v."sale_price")                                              AS total_revenue,
        SUM(ii."cost")                                                   AS total_cost,
        SUM(v."sale_price") - SUM(ii."cost")                             AS profit
    FROM   valid_order_items                       v
    JOIN   THELOOK_ECOMMERCE.THELOOK_ECOMMERCE."INVENTORY_ITEMS"  ii
           ON ii."id" = v."inventory_item_id"
    JOIN   THELOOK_ECOMMERCE.THELOOK_ECOMMERCE."PRODUCTS"         p
           ON p."id" = v."product_id"
    GROUP BY
        order_month,
        product_name
), ranked AS (   -- rank products by profit within each month
    SELECT
        order_month,
        product_name,
        ROUND(profit, 4) AS profit,
        ROW_NUMBER() OVER (PARTITION BY order_month ORDER BY profit DESC) AS rn
    FROM monthly_product_profit
)
SELECT
    TO_CHAR(order_month, 'YYYY-MM') AS "MONTH",
    product_name                    AS "PRODUCT_NAME",
    profit                          AS "PROFIT"
FROM   ranked
WHERE  rn <= 3                      -- top 3 per month
ORDER BY
    order_month,
    rn;