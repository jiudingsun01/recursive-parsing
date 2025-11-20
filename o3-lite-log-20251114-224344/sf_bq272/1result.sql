WITH valid_order_items AS (
    /* 1.  Keep only order-items that
          – belong to orders that were NOT cancelled
          – themselves are NOT cancelled
          – have NOT been returned                                              */
    SELECT
        oi."id",
        oi."product_id",
        oi."inventory_item_id",
        oi."sale_price",
        oi."created_at"
    FROM THELOOK_ECOMMERCE.THELOOK_ECOMMERCE."ORDER_ITEMS"  oi
    JOIN THELOOK_ECOMMERCE.THELOOK_ECOMMERCE."ORDERS"       o
          ON oi."order_id" = o."order_id"
    WHERE o."status"      <> 'Cancelled'
      AND oi."status"     <> 'Cancelled'
      AND oi."returned_at" IS NULL
),
sales_vs_cost AS (
    /* 2.  Attach inventory cost and compute month, then aggregate to
          get sales, cost and profit per product per month                    */
    SELECT
        DATE_TRUNC('month', TO_TIMESTAMP_NTZ(v."created_at"/1000000)) AS month_start,
        v."product_id",
        p."name"                                                   AS product_name,
        SUM(v."sale_price")                                        AS total_sales,
        SUM(ii."cost")                                             AS total_cost,
        SUM(v."sale_price") - SUM(ii."cost")                       AS profit
    FROM valid_order_items                  v
    JOIN THELOOK_ECOMMERCE.THELOOK_ECOMMERCE."INVENTORY_ITEMS" ii
         ON v."inventory_item_id" = ii."id"
    JOIN THELOOK_ECOMMERCE.THELOOK_ECOMMERCE."PRODUCTS"       p
         ON v."product_id" = p."id"
    WHERE month_start BETWEEN '2019-01-01' AND '2022-08-01'
    GROUP BY month_start, v."product_id", p."name"
),
ranked_profits AS (
    /* 3.  Rank products by profit within each month                          */
    SELECT
        month_start,
        product_name,
        profit,
        ROW_NUMBER() OVER (PARTITION BY month_start ORDER BY profit DESC, product_name) AS rn
    FROM sales_vs_cost
)
SELECT
    TO_CHAR(month_start, 'YYYY-MM') AS month,
    product_name,
    ROUND(profit, 4)                AS profit
FROM ranked_profits
WHERE rn <= 3
ORDER BY month_start, rn;