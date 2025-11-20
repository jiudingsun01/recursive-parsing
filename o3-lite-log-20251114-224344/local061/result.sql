WITH france_sales AS (
    /* 1.  Sales in France for 2019-2020, filtered by required promo & channel rows */
    SELECT
        s.prod_id,
        t.calendar_year  AS yr,
        t.calendar_month_number AS mon,
        SUM(s.amount_sold) AS total_amount_local
    FROM sales       AS s
    JOIN customers   AS cu  ON cu.cust_id   = s.cust_id
    JOIN countries   AS co  ON co.country_id = cu.country_id
    JOIN promotions  AS p   ON p.promo_id   = s.promo_id   AND p.promo_total_id = 1
    JOIN channels    AS ch  ON ch.channel_id = s.channel_id AND ch.channel_total_id = 1
    JOIN times       AS t   ON t.time_id    = s.time_id
    WHERE
          co.country_name = 'France'
      AND t.calendar_year IN (2019, 2020)
    GROUP BY
        s.prod_id, t.calendar_year, t.calendar_month_number
),
/* 2.  Keep only product-month pairs that exist in BOTH 2019 and 2020,
       bring the two years side-by-side                               */
prod_month_pairs AS (
    SELECT
        f19.prod_id,
        f19.mon,
        f19.total_amount_local  AS amt_2019,
        f20.total_amount_local  AS amt_2020
    FROM france_sales f19
    JOIN france_sales f20
         ON f19.prod_id = f20.prod_id
        AND f19.mon     = f20.mon
        AND f19.yr      = 2019
        AND f20.yr      = 2020
),
/* 3.  Project 2021 local-currency sales using growth rate
         growth_rate = (amt_2020 - amt_2019) / amt_2019
         projected_2021 = amt_2020 * (1 + growth_rate)                */
projected_local AS (
    SELECT
        prod_id,
        mon,
        CASE 
            WHEN amt_2019 > 0
                 THEN amt_2020 * (1 + (amt_2020 - amt_2019) * 1.0 / amt_2019)
            ELSE NULL
        END AS projected_2021_local
    FROM prod_month_pairs
    WHERE amt_2019 > 0                  -- avoid divide-by-zero
),
/* 4.  Convert projected 2021 sales to USD using 2021 FX rates         */
projected_usd AS (
    SELECT
        pl.mon,
        pl.prod_id,
        (pl.projected_2021_local / cur.to_us) AS projected_2021_usd
    FROM projected_local pl
    JOIN currency cur
         ON cur.country = 'France'
        AND cur.year    = 2021
        AND cur.month   = pl.mon
    WHERE pl.projected_2021_local IS NOT NULL
)
/* 5.  Average projected 2021 USD sales per month                      */
SELECT
    mon                       AS month,
    ROUND(AVG(projected_2021_usd), 4) AS avg_projected_sales_usd
FROM projected_usd
GROUP BY
    mon
ORDER BY
    mon;