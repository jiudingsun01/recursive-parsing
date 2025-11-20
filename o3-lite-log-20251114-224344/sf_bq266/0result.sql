/*  Lowest-profit product(s) with at least one sale in every month of 2020 */
WITH sales_2020 AS (
    /* All product sales that occurred in 2020                                  */
    SELECT
        DATE_TRUNC(
            'month',
            TO_TIMESTAMP( "sold_at" / 1000000 )
        )                          AS sale_month,
        ii."product_id"
    FROM THELOOK_ECOMMERCE.THELOOK_ECOMMERCE."INVENTORY_ITEMS"  ii
    WHERE "sold_at" IS NOT NULL
      AND DATE_PART( 'year', TO_TIMESTAMP( "sold_at" / 1000000 ) ) = 2020
),
profit_per_product AS (
    /* Attach cost and retail price to compute profit for each product         */
    SELECT
        s.sale_month,
        p."id"                       AS product_id,
        p."name"                     AS product_name,
        (p."retail_price" - p."cost") AS profit
    FROM sales_2020 s
    JOIN THELOOK_ECOMMERCE.THELOOK_ECOMMERCE."PRODUCTS"  p
          ON p."id" = s."product_id"
),
min_profit_per_month AS (
    /* Determine the minimum profit within each month                          */
    SELECT
        sale_month,
        MIN(profit) AS min_profit
    FROM profit_per_product
    GROUP BY sale_month
),
lowest_profit_products AS (
    /* Keep the product(s) whose profit equals that minimum per month          */
    SELECT
        ppp.sale_month,
        ppp.product_name,
        ppp.profit
    FROM profit_per_product ppp
    JOIN min_profit_per_month m
      ON  ppp.sale_month = m.sale_month
     AND ppp.profit      = m.min_profit
)
SELECT
    TO_CHAR(sale_month, 'YYYY-MM') AS month,
    product_name
FROM lowest_profit_products
ORDER BY sale_month ASC, product_name;