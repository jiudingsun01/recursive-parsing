WITH france_customers AS (          -- 1. customers that live in France
    SELECT cust_id
    FROM   customers
    WHERE  country_id = (SELECT country_id 
                         FROM   countries 
                         WHERE  country_name = 'France')
),
sales_filtered AS (                -- 2. France-only sales (promo_total_id = 1, channel_total_id = 1)
    SELECT s.amount_sold,
           t.calendar_year  AS yr,
           t.calendar_month_number AS mn
    FROM   sales       AS s
    JOIN   france_customers fc ON fc.cust_id = s.cust_id
    JOIN   times       t  ON t.time_id = s.time_id
    JOIN   promotions  p  ON p.promo_id   = s.promo_id
    JOIN   channels    ch ON ch.channel_id = s.channel_id
    WHERE  p.promo_total_id    = 1
      AND  ch.channel_total_id = 1
      AND  t.calendar_year IN (2019, 2020)
),
monthly_avg AS (                   -- 3. average sales (local currency) per month & year
    SELECT yr,
           mn,
           AVG(amount_sold) AS avg_sales
    FROM   sales_filtered
    GROUP  BY yr, mn
),
growth AS (                        -- 4. growth factor from 2019 to 2020 for every month
    SELECT m20.mn,
           m19.avg_sales AS avg_2019,
           m20.avg_sales AS avg_2020,
           CASE 
               WHEN m19.avg_sales > 0 THEN m20.avg_sales / m19.avg_sales
               ELSE NULL
           END AS growth_factor
    FROM   monthly_avg m19
    JOIN   monthly_avg m20
           ON m19.mn = m20.mn
          AND m19.yr = 2019
          AND m20.yr = 2020
),
projected_2021 AS (                -- 5. project 2021 monthly averages in local currency
    SELECT mn AS calendar_month_number,
           avg_2020 * growth_factor AS proj_local
    FROM   growth
),
proj_usd AS (                       -- 6. convert projected amounts to USD
    SELECT p.calendar_month_number,
           p.proj_local * cu.to_us AS proj_usd
    FROM   projected_2021 p
    JOIN   currency cu
           ON cu.country = 'France'
          AND cu.year    = 2021
          AND cu.month   = p.calendar_month_number
),
ordered AS (                        -- 7. order months & prepare to compute median
    SELECT proj_usd,
           ROW_NUMBER() OVER (ORDER BY calendar_month_number) AS rn,
           COUNT(*)  OVER () AS cnt
    FROM   proj_usd
)
-- 8. median of the 12 projected monthly averages (even count ⇒ average of 6th & 7th)
SELECT ROUND(AVG(proj_usd), 4) AS median_projected_avg_monthly_sales_usd
FROM   ordered
WHERE  rn IN (cnt/2, cnt/2 + 1);