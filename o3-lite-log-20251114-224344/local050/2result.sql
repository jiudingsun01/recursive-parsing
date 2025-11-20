WITH monthly AS (
    /* 1.  Average monthly sales (already in local currency) converted to USD
          for France in 2019-2020, limited to promo_total_id = 1
          and channel_total_id = 1                                   */
    SELECT
        CAST(STRFTIME('%Y', s.time_id) AS INTEGER) AS yr,
        CAST(STRFTIME('%m', s.time_id) AS INTEGER) AS mon,
        AVG(s.amount_sold * COALESCE(curr.to_us,1))        AS avg_usd
    FROM   sales        AS s
    JOIN   customers    AS cu   ON cu.cust_id    = s.cust_id
    JOIN   countries    AS co   ON co.country_id = cu.country_id
    JOIN   promotions   AS p    ON p.promo_id    = s.promo_id
    JOIN   channels     AS ch   ON ch.channel_id = s.channel_id
    LEFT JOIN currency  AS curr
           ON  curr.country = co.country_name
           AND curr.year    = CAST(STRFTIME('%Y',s.time_id) AS INTEGER)
           AND curr.month   = CAST(STRFTIME('%m',s.time_id) AS INTEGER)
    WHERE  co.country_name   = 'France'
      AND  p.promo_total_id  = 1
      AND  ch.channel_total_id = 1
      AND  CAST(STRFTIME('%Y', s.time_id) AS INTEGER) IN (2019, 2020)
    GROUP BY yr, mon
),
/* 2.  Compute growth rate from 2019 to 2020 for each month            */
growth AS (
    SELECT
        m19.mon,
        m19.avg_usd AS avg_2019,
        m20.avg_usd AS avg_2020,
        CASE 
            WHEN m19.avg_usd = 0 THEN NULL
            ELSE (m20.avg_usd - m19.avg_usd) * 1.0 / m19.avg_usd
        END AS growth_rate
    FROM monthly AS m19
    JOIN monthly AS m20
      ON m19.mon = m20.mon
     AND m19.yr  = 2019
     AND m20.yr  = 2020
),
/* 3.  Project 2021 average monthly sales using the 19→20 growth rate  */
projected AS (
    SELECT
        mon,
        /* apply (1 + growth_rate) to 2020 average to get 2021 projection */
        avg_2020 * (1 + COALESCE(growth_rate,0)) AS projected_avg_2021
    FROM   growth
),
/* 4.  Order projected monthly averages to compute median              */
ordered AS (
    SELECT
        projected_avg_2021,
        ROW_NUMBER() OVER (ORDER BY projected_avg_2021)          AS rn,
        COUNT(*)      OVER ()                                    AS cnt
    FROM   projected
)
/* 5.  Median of projected monthly averages                           */
SELECT 
    ROUND(AVG(projected_avg_2021),4) AS median_projected_avg_monthly_sales_usd_2021
FROM   ordered
WHERE  rn IN ( (cnt + 1) / 2, (cnt + 2) / 2 );