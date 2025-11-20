WITH france_customers AS (
    SELECT  c.cust_id
    FROM    customers c
    JOIN    countries co
           ON c.country_id = co.country_id
    WHERE   co.country_name = 'France'
),
fr_sales AS (       -- 2019-2020 monthly sales (only valid promos & channels)
    SELECT  s.prod_id,
            t.calendar_year  AS year,
            t.calendar_month_number AS month,
            SUM(s.amount_sold) AS amount
    FROM    sales       s
    JOIN    france_customers fc   ON s.cust_id   = fc.cust_id
    JOIN    promotions  p         ON s.promo_id  = p.promo_id
                                  AND p.promo_total_id = 1
    JOIN    channels    ch        ON s.channel_id = ch.channel_id
                                  AND ch.channel_total_id = 1
    JOIN    times       t         ON s.time_id   = t.time_id
    WHERE   t.calendar_year IN (2019, 2020)
    GROUP BY s.prod_id, t.calendar_year, t.calendar_month_number
),
growth AS (          -- 2019-2020 growth factor per product & month
    SELECT  s20.prod_id,
            s20.month,
            s19.amount                             AS amt2019,
            s20.amount                             AS amt2020,
            CASE
                WHEN s19.amount > 0
                THEN (s20.amount * 1.0) / s19.amount   -- growth factor
            END                                      AS growth_factor
    FROM    fr_sales s19
    JOIN    fr_sales s20
           ON s19.prod_id = s20.prod_id
          AND s19.month   = s20.month
    WHERE   s19.year = 2019
      AND   s20.year = 2020
),
projected_local AS ( -- project 2021 sales in local currency
    SELECT  prod_id,
            month,
            amt2020 * growth_factor AS projected_amt_local
    FROM    growth
    WHERE   growth_factor IS NOT NULL
),
projected_usd AS (   -- convert projected 2021 sales to USD
    SELECT  pl.month,
            pl.prod_id,
            pl.projected_amt_local * cur.to_us AS projected_amt_usd
    FROM    projected_local pl
    JOIN    currency cur
           ON cur.country = 'France'
          AND cur.year    = 2021
          AND cur.month   = pl.month
)
SELECT  pu.month                             AS month,
        ROUND(AVG(pu.projected_amt_usd), 4)  AS avg_projected_sales_usd
FROM    projected_usd pu
GROUP BY pu.month
ORDER BY pu.month;