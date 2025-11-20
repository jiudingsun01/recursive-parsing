WITH sales_2020 AS (
    /* 1.  All order-item lines that occurred in 2020, matched with their product data  */
    SELECT
        DATE_TRUNC('month',
                   TO_TIMESTAMP_NTZ("oi"."created_at" / 1000000))           AS "month_start",
        "p"."name"                                                        AS "product_name",
        ("p"."retail_price" - "p"."cost")                                 AS "profit"
    FROM THELOOK_ECOMMERCE.THELOOK_ECOMMERCE.ORDER_ITEMS  AS "oi"
    JOIN THELOOK_ECOMMERCE.THELOOK_ECOMMERCE.PRODUCTS     AS "p"
          ON "oi"."product_id" = "p"."id"
    WHERE TO_TIMESTAMP_NTZ("oi"."created_at" / 1000000)
              BETWEEN '2020-01-01' AND '2020-12-31 23:59:59'
          /* treat only lines that actually represent a sale (exclude cancelled) */
          AND "oi"."status" NOT ILIKE 'Cancelled'
),

/* 2.  Minimum profit recorded in every month of 2020 (where sales exist)            */
monthly_min AS (
    SELECT
        "month_start",
        MIN("profit") AS "min_profit"
    FROM sales_2020
    GROUP BY "month_start"
)

/* 3.  Pick the product(s) whose profit equals the monthly minimum                    */
SELECT
    TO_CHAR(m."month_start", 'YYYY-MM') AS "month",
    s."product_name"
FROM monthly_min        m
JOIN sales_2020         s
      ON     s."month_start" = m."month_start"
         AND s."profit"      = m."min_profit"
ORDER BY
    m."month_start",
    s."product_name";