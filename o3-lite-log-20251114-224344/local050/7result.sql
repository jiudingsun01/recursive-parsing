WITH france AS (
    SELECT country_id
    FROM countries
    WHERE country_name = 'France'
),
filtered_sales AS (          -- 2019-2020 sales for France, promo_total_id = 1, channel_total_id = 1
    SELECT s.amount_sold,
           s.time_id
    FROM   sales s
    JOIN   promotions p ON p.promo_id = s.promo_id
                       AND p.promo_total_id = 1
    JOIN   channels ch  ON ch.channel_id = s.channel_id
                       AND ch.channel_total_id = 1
    JOIN   customers cu ON cu.cust_id = s.cust_id
    JOIN   france f     ON cu.country_id = f.country_id
),
monthly_sales AS (           -- aggregate to month and convert to USD
    SELECT t.calendar_year AS yr,
           t.calendar_month_number AS mon,
           SUM(s.amount_sold * COALESCE(cr.to_us,1)) AS usd_sales
    FROM   filtered_sales s
    JOIN   times t ON t.time_id = s.time_id
    LEFT JOIN currency cr
           ON cr.country = 'France'
          AND cr.year    = t.calendar_year
          AND cr.month   = t.calendar_month_number
    WHERE  t.calendar_year IN (2019, 2020)
    GROUP  BY t.calendar_year, t.calendar_month_number
),
growth AS (                  -- compute 2019-2020 growth factor by month
    SELECT m19.mon,
           m19.usd_sales AS s2019,
           m20.usd_sales AS s2020,
           CASE 
               WHEN m19.usd_sales <> 0 THEN m20.usd_sales / m19.usd_sales
           END AS growth_factor
    FROM   monthly_sales m19
    JOIN   monthly_sales m20
         ON m19.mon = m20.mon
        AND m19.yr  = 2019
        AND m20.yr  = 2020
),
proj2021 AS (                -- projected 2021 monthly sales
    SELECT mon,
           s2020 * growth_factor AS proj_usd
    FROM   growth
    WHERE  growth_factor IS NOT NULL
),
ordered AS (                 -- order for median calculation
    SELECT proj_usd,
           ROW_NUMBER() OVER (ORDER BY proj_usd) AS rn,
           COUNT(*)  OVER ()                      AS cnt
    FROM   proj2021
)
SELECT ROUND(AVG(proj_usd),4) AS median_projected_monthly_sales_usd
FROM   ordered
WHERE  rn IN ( (cnt + 1) / 2, (cnt + 2) / 2 );