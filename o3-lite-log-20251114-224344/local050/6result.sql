WITH monthly_sales AS (
    /* 1.  Calculate monthly sales (in USD) for France for 2019-2020              */
    SELECT
        t.calendar_year  AS yr,
        t.calendar_month_number AS mon,
        SUM(s.amount_sold * COALESCE(cur.to_us,1)) AS usd_month_total
    FROM   sales             AS s
    JOIN   customers         AS cu  ON cu.cust_id   = s.cust_id
    JOIN   countries         AS co  ON co.country_id = cu.country_id
    JOIN   times             AS t   ON t.time_id    = s.time_id
    JOIN   promotions        AS p   ON p.promo_id   = s.promo_id
    JOIN   channels          AS ch  ON ch.channel_id = s.channel_id
    LEFT JOIN currency       AS cur ON cur.country = co.country_name
                                    AND cur.year    = t.calendar_year
                                    AND cur.month   = t.calendar_month_number
    WHERE  co.country_name      = 'France'
      AND  p.promo_total_id     = 1         -- required filter
      AND  ch.channel_total_id  = 1         -- required filter
      AND  t.calendar_year IN (2019, 2020)  -- only 2019 & 2020 data
    GROUP BY t.calendar_year, t.calendar_month_number
),
proj_2021 AS (
    /* 2.  Derive 2021 projected monthly sales using growth from 2019→2020       */
    SELECT
        m20.mon,
        m19.usd_month_total AS sales_2019,
        m20.usd_month_total AS sales_2020,
        -- growth factor = sales_2020 / sales_2019 ; projected 2021 = sales_2020 * growth_factor
        CASE 
            WHEN m19.usd_month_total > 0
            THEN m20.usd_month_total * (m20.usd_month_total / m19.usd_month_total)
        END AS projected_2021_usd
    FROM monthly_sales AS m19
    JOIN monthly_sales AS m20
          ON m19.mon = m20.mon
         AND m19.yr  = 2019
         AND m20.yr  = 2020
),
median_calc AS (
    /* 3.  Prepare ordered list of projected monthly averages                     */
    SELECT
        projected_2021_usd      AS proj_val,
        ROW_NUMBER() OVER (ORDER BY projected_2021_usd)              AS rn,
        COUNT(*)     OVER ()                                        AS cnt
    FROM   proj_2021
    WHERE  projected_2021_usd IS NOT NULL
)
/* 4.  Median of the monthly averages (projected 2021 sales in USD)              */
SELECT ROUND(AVG(proj_val), 4) AS median_projected_monthly_sales_usd
FROM   median_calc
WHERE  rn IN ( (cnt + 1) / 2, (cnt + 2) / 2 );