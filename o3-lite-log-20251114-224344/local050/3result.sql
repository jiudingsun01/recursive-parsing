WITH monthly_sales AS (                -- 1.  France 2019-2020 sales in USD, month by month
    SELECT
        t.calendar_year                AS yr,
        t.calendar_month_number        AS mon,
        SUM(s.amount_sold * COALESCE(cr.to_us,1)) AS usd_sales
    FROM   sales        AS s
    JOIN   customers    AS cu  ON cu.cust_id   = s.cust_id
    JOIN   countries    AS co  ON co.country_id= cu.country_id
    JOIN   promotions   AS p   ON p.promo_id   = s.promo_id
    JOIN   channels     AS ch  ON ch.channel_id= s.channel_id
    JOIN   times        AS t   ON t.time_id    = s.time_id
    LEFT JOIN currency  AS cr  ON cr.country = co.country_name
                               AND cr.year    = t.calendar_year
                               AND cr.month   = t.calendar_month_number
    WHERE  co.country_name   = 'France'
      AND  t.calendar_year   IN (2019, 2020)
      AND  p.promo_total_id  = 1
      AND  ch.channel_total_id = 1
    GROUP  BY t.calendar_year, t.calendar_month_number
),

sales_2019 AS (                       -- 2. isolate 2019
    SELECT mon, usd_sales AS sales_2019
    FROM   monthly_sales
    WHERE  yr = 2019
),
sales_2020 AS (                       -- 3. isolate 2020
    SELECT mon, usd_sales AS sales_2020
    FROM   monthly_sales
    WHERE  yr = 2020
),

projected_2021 AS (                   -- 4. project each 2021 month using 2019-2020 growth
    SELECT
        s20.mon,
        CASE 
            WHEN s19.sales_2019 IS NOT NULL 
                 AND s19.sales_2019 <> 0
            THEN s20.sales_2020 * (1 + (s20.sales_2020 - s19.sales_2019)*1.0 / s19.sales_2019)
            ELSE NULL
        END AS proj_usd
    FROM   sales_2020 s20
    JOIN   sales_2019 s19 USING (mon)
),

ordered AS (                          -- 5. order projected 2021 monthly averages
    SELECT
        proj_usd,
        ROW_NUMBER() OVER (ORDER BY proj_usd)          AS rn,
        COUNT(*)    OVER ()                            AS cnt
    FROM   projected_2021
    WHERE  proj_usd IS NOT NULL
),

median_calc AS (                      -- 6. pick middle value(s) and average if needed
    SELECT AVG(proj_usd) AS median_value
    FROM   ordered
    WHERE  rn IN ( (cnt + 1)/2, (cnt + 2)/2 )
)

SELECT ROUND(median_value, 4) AS median_projected_monthly_sales_usd_2021
FROM   median_calc;