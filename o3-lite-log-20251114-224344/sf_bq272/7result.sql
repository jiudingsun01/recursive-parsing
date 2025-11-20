WITH monthly_product_profit AS (

    /* 1.  Gather every sold order‐item, attach its order (to read order status), 
          its inventory item (to get cost), and the product (to get name). 
          Keep only items that were really sold (not cancelled / returned).       */
    SELECT
        DATE_TRUNC('MONTH',
                   TO_TIMESTAMP_NTZ(oi."created_at"/1000000)      /* micro-seconds → timestamp */
                  )                                   AS "order_month",

        p."name"                                      AS "product_name",

        SUM(oi."sale_price")                          AS "total_sales",
        SUM(ii."cost")                                AS "total_cost",

        SUM(oi."sale_price") - SUM(ii."cost")         AS "profit"
    FROM  "THELOOK_ECOMMERCE"."THELOOK_ECOMMERCE"."ORDER_ITEMS"        AS oi
    JOIN  "THELOOK_ECOMMERCE"."THELOOK_ECOMMERCE"."ORDERS"             AS o
          ON oi."order_id" = o."order_id"
    JOIN  "THELOOK_ECOMMERCE"."THELOOK_ECOMMERCE"."INVENTORY_ITEMS"    AS ii
          ON oi."inventory_item_id" = ii."id"
    JOIN  "THELOOK_ECOMMERCE"."THELOOK_ECOMMERCE"."PRODUCTS"           AS p
          ON oi."product_id" = p."id"
    WHERE  oi."returned_at" IS NULL                           -- exclude returned items
      AND  UPPER(oi."status") NOT IN ('CANCELLED','RETURNED') -- exclude cancelled/returned items
      AND  UPPER(o."status")  NOT IN ('CANCELLED','RETURNED') -- exclude orders that were cancelled/returned
      AND  TO_DATE(TO_TIMESTAMP_NTZ(oi."created_at"/1000000))
              BETWEEN '2019-01-01' AND '2022-08-31'           -- limit to required date range
    GROUP BY 1, 2
)

SELECT
    TO_CHAR("order_month", 'YYYY-MM') AS "month",
    "product_name",
    ROUND("profit", 4)               AS "profit"
FROM (
    /* 2.  Rank products by monthly profit and keep the top 3 per month */
    SELECT  *,
            DENSE_RANK() OVER (PARTITION BY "order_month"
                               ORDER BY "profit" DESC) AS rnk
    FROM    monthly_product_profit
)
WHERE  rnk <= 3
ORDER BY "order_month", rnk;