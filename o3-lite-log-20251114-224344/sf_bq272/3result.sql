WITH valid_order_items AS (   -- keep only non-cancelled / non-returned sales within the required period
    SELECT 
        oi."product_id",
        oi."inventory_item_id",
        oi."sale_price",
        oi."created_at"
    FROM THELOOK_ECOMMERCE.THELOOK_ECOMMERCE."ORDER_ITEMS"  oi
    JOIN THELOOK_ECOMMERCE.THELOOK_ECOMMERCE."ORDERS"       o
          ON oi."order_id" = o."order_id"
    WHERE o."status"        <> 'Cancelled'          -- exclude cancelled orders
      AND o."returned_at"   IS NULL                 -- exclude returned orders
      AND oi."status"       <> 'Cancelled'          -- exclude cancelled order-items
      AND oi."returned_at"  IS NULL                 -- exclude returned order-items
      AND TO_DATE(TO_TIMESTAMP_LTZ(oi."created_at" / 1000000)) 
            BETWEEN DATE '2019-01-01' AND DATE '2022-08-31'
),  
item_financials AS (        -- attach cost of each sold inventory item and place it in its sale month
    SELECT
        voi."product_id",
        ii."cost",
        voi."sale_price",
        DATE_TRUNC('month', TO_TIMESTAMP_LTZ(voi."created_at" / 1000000)) AS sale_month
    FROM valid_order_items        voi
    JOIN THELOOK_ECOMMERCE.THELOOK_ECOMMERCE."INVENTORY_ITEMS"  ii
          ON voi."inventory_item_id" = ii."id"
),  
product_month_profit AS (   -- aggregate to get profit per product per month
    SELECT
        sale_month,
        "product_id",
        SUM("sale_price") AS total_sales,
        SUM("cost")       AS total_cost,
        SUM("sale_price") - SUM("cost") AS profit
    FROM item_financials
    GROUP BY sale_month, "product_id"
),  
with_names AS (             -- bring in product names
    SELECT 
        pmp.sale_month,
        pmp."product_id",
        p."name" AS product_name,
        pmp.profit
    FROM product_month_profit pmp
    JOIN THELOOK_ECOMMERCE.THELOOK_ECOMMERCE."PRODUCTS" p
          ON pmp."product_id" = p."id"
),  
ranked AS (                 -- rank products by profit within each month
    SELECT
        sale_month,
        product_name,
        ROUND(profit, 4) AS profit,
        ROW_NUMBER() OVER (PARTITION BY sale_month ORDER BY profit DESC) AS rn
    FROM with_names
)
SELECT
    TO_CHAR(sale_month, 'YYYY-MM') AS "month",
    product_name,
    profit
FROM ranked
WHERE rn <= 3                         -- top three per month
ORDER BY sale_month, rn;