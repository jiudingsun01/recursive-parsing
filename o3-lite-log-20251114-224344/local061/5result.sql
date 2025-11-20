WITH filtered_sales AS (
    /* 1. Keep only sales:
          • made to customers in France
          • whose promotion belongs to promo_total_id = 1
          • whose channel belongs to channel_total_id = 1
          • that happened in 2019 or 2020                                           */
    SELECT  s.prod_id,
            s.time_id,
            s.amount_sold
    FROM    sales       AS s
    JOIN    customers   AS cu  ON cu.cust_id   = s.cust_id
    JOIN    countries   AS co  ON co.country_id = cu.country_id
    JOIN    promotions  AS pr  ON pr.promo_id   = s.promo_id
    JOIN    channels    AS ch  ON ch.channel_id = s.channel_id
    WHERE   co.country_name     = 'France'
      AND   pr.promo_total_id   = 1
      AND   ch.channel_total_id = 1
      AND   strftime('%Y', s.time_id) IN ('2019','2020')
),
sales_monthly AS (
    /* 2. Monthly sales (per product, per month, per year)                         */
    SELECT  prod_id,
            CAST(strftime('%Y', time_id) AS INTEGER)  AS yr,
            CAST(strftime('%m', time_id) AS INTEGER)  AS mo,
            SUM(amount_sold)                         AS total_amt
    FROM    filtered_sales
    GROUP BY prod_id, yr, mo
),
growth AS (
    /* 3. Growth rate from 2019 ⇒ 2020 for the same product & month                */
    SELECT  s19.prod_id,
            s19.mo                                            AS month,
            s19.total_amt                                     AS amt_2019,
            s20.total_amt                                     AS amt_2020,
            CASE
                WHEN s19.total_amt <> 0
                     THEN (s20.total_amt - s19.total_amt) * 1.0 / s19.total_amt
            END                                               AS growth_rate
    FROM    sales_monthly  AS s19
    JOIN    sales_monthly  AS s20
           ON s20.prod_id = s19.prod_id
          AND s20.mo      = s19.mo
    WHERE   s19.yr = 2019
      AND   s20.yr = 2020
      AND   s19.total_amt <> 0
),
projection_local AS (
    /* 4. Apply the growth rate to 2020 amount to project 2021 (local currency)    */
    SELECT  prod_id,
            month,
            amt_2020 * (1 + growth_rate) AS proj_2021_local
    FROM    growth
    WHERE   growth_rate IS NOT NULL
),
projection_usd AS (
    /* 5. Convert projected 2021 amounts to USD using 2021 FX rates                */
    SELECT  pl.month,
            pl.prod_id,
            pl.proj_2021_local * IFNULL(cr.to_us,1) AS proj_2021_usd
    FROM    projection_local AS pl
    LEFT JOIN currency AS cr
           ON  cr.country = 'France'
           AND cr.year    = 2021
           AND cr.month   = pl.month
)
-- 6. Average projected monthly sales in USD for France (one row per month)
SELECT  month                                               AS month,
        ROUND(AVG(proj_2021_usd), 4)                        AS average_projected_monthly_sales_usd
FROM    projection_usd
GROUP BY month
ORDER BY month;