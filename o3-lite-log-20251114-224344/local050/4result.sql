WITH
-- 1. get France id
france AS (
    SELECT country_id, country_name
    FROM countries
    WHERE country_name = 'France'
),
-- 2. sales in 2019-2020 for France, only promo_total_id =1 and channel_total_id =1
fr_sales AS (
    SELECT 
        s.amount_sold,
        t.calendar_year  AS yr,
        t.calendar_month_number AS mon
    FROM sales            AS s
    JOIN customers        AS cu ON cu.cust_id    = s.cust_id
    JOIN france           AS fr ON fr.country_id = cu.country_id
    JOIN channels         AS ch ON ch.channel_id = s.channel_id
                               AND ch.channel_total_id = 1
    JOIN promotions       AS pr ON pr.promo_id   = s.promo_id
                               AND pr.promo_total_id = 1
    JOIN times            AS t  ON t.time_id     = s.time_id
),
-- 3. convert every sale to USD
fr_sales_usd AS (
    SELECT 
        fs.yr,
        fs.mon,
        fs.amount_sold * cur.to_us AS amt_usd
    FROM fr_sales fs
    JOIN currency  cur
      ON cur.country = 'France'
     AND cur.year    = fs.yr
     AND cur.month   = fs.mon
),
-- 4. average sale amount per month for 2019 & 2020
monthly_avg AS (
    SELECT
        yr,
        mon,
        AVG(amt_usd) AS avg_amt
    FROM fr_sales_usd
    WHERE yr IN (2019, 2020)
    GROUP BY yr, mon
),
-- 5. pivot 2019 vs 2020, compute growth rate and project 2021 monthly averages
proj_2021 AS (
    SELECT
        m19.mon,
        m19.avg_amt AS avg_2019,
        m20.avg_amt AS avg_2020,
        CASE
            WHEN m19.avg_amt = 0 THEN NULL
            ELSE (m20.avg_amt - m19.avg_amt)*1.0 / m19.avg_amt
        END                     AS growth_rate,
        CASE
            WHEN m19.avg_amt IS NULL THEN NULL
            ELSE m20.avg_amt * (1 + (m20.avg_amt - m19.avg_amt)*1.0 / m19.avg_amt)
        END                     AS avg_2021
    FROM monthly_avg m19
    JOIN monthly_avg m20
         ON m19.mon = m20.mon
        AND m19.yr  = 2019
        AND m20.yr  = 2020
),
-- 6. rank projected monthly averages to compute median
ranked AS (
    SELECT
        avg_2021 AS val,
        ROW_NUMBER() OVER (ORDER BY avg_2021)            AS rn,
        COUNT(*)    OVER ()                              AS cnt
    FROM proj_2021
    WHERE avg_2021 IS NOT NULL
)
-- 7. median of the 12 projected monthly averages (average of 6th & 7th)
SELECT
    ROUND(AVG(val), 4) AS median_projected_monthly_sales_usd
FROM ranked
WHERE rn IN ( (cnt + 1) / 2, (cnt + 2) / 2 );