WITH filtered_sales AS (          -- sales in France with the requested promo & channel restrictions
    SELECT  s.prod_id,
            s.amount_sold,
            t.calendar_year  AS year,
            t.calendar_month_number AS month
    FROM    sales       s
    JOIN    customers   cu  ON cu.cust_id   = s.cust_id
    JOIN    countries   co  ON co.country_id = cu.country_id
    JOIN    promotions  pr  ON pr.promo_id   = s.promo_id
    JOIN    channels    ch  ON ch.channel_id = s.channel_id
    JOIN    times       t   ON t.time_id     = s.time_id
    WHERE   co.country_name   = 'France'
      AND   pr.promo_total_id = 1
      AND   ch.channel_total_id = 1
      AND   t.calendar_year IN (2019, 2020)
),
monthly_prod_sales AS (          -- monthly sales per product for 2019 & 2020
    SELECT  prod_id,
            month,
            year,
            SUM(amount_sold) AS total_sales
    FROM    filtered_sales
    GROUP BY prod_id, month, year
),
sales_2019 AS ( SELECT prod_id, month, total_sales AS sales_2019
                FROM   monthly_prod_sales
                WHERE  year = 2019 ),
sales_2020 AS ( SELECT prod_id, month, total_sales AS sales_2020
                FROM   monthly_prod_sales
                WHERE  year = 2020 ),
growth AS (                      -- compute growth & project 2021 sales per product & month
    SELECT  s20.prod_id,
            s20.month,
            s19.sales_2019,
            s20.sales_2020,
            CASE
                WHEN s19.sales_2019 <> 0
                THEN (s20.sales_2020 - s19.sales_2019) * 1.0 / s19.sales_2019
            END AS growth_rate,
            CASE
                WHEN s19.sales_2019 <> 0
                THEN s20.sales_2020 * (1 + (s20.sales_2020 - s19.sales_2019) * 1.0 / s19.sales_2019)
            END AS projected_2021_local
    FROM    sales_2020 s20
    JOIN    sales_2019 s19
           ON s20.prod_id = s19.prod_id
          AND s20.month   = s19.month
),
projected_usd AS (               -- convert projected 2021 sales to USD
    SELECT  g.month,
            g.projected_2021_local * cu.to_us AS projected_2021_usd
    FROM    growth g
    JOIN    currency cu
           ON cu.country = 'France'
          AND cu.year    = 2021
          AND cu.month   = g.month
    WHERE   g.projected_2021_local IS NOT NULL
)
-- final average projected sales in USD per month for 2021
SELECT  month,
        ROUND(AVG(projected_2021_usd), 4) AS avg_projected_sales_usd
FROM    projected_usd
GROUP BY month
ORDER BY month;