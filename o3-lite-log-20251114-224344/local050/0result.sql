WITH monthly_sales AS (              -- 1. 2019-2020 monthly sales for France, filtered by promo_total_id=1 & channel_total_id=1, converted to USD
    SELECT
        CAST(strftime('%Y', s.time_id) AS INTEGER)  AS sales_year,
        CAST(strftime('%m', s.time_id) AS INTEGER)  AS sales_month,
        SUM(s.amount_sold / cr.to_us)               AS usd_sales
    FROM       sales              AS s
    JOIN       customers          AS cu  ON cu.cust_id   = s.cust_id
    JOIN       countries          AS co  ON co.country_id = cu.country_id
    JOIN       promotions         AS pr  ON pr.promo_id   = s.promo_id
    JOIN       channels           AS ch  ON ch.channel_id = s.channel_id
    JOIN       currency           AS cr  ON cr.country    = co.country_name
                                         AND cr.year      = CAST(strftime('%Y', s.time_id) AS INTEGER)
                                         AND cr.month     = CAST(strftime('%m', s.time_id) AS INTEGER)
    WHERE      co.country_name = 'France'
           AND pr.promo_total_id   = 1        -- only promos aggregated in promotions table
           AND ch.channel_total_id = 1        -- only channels aggregated in channels  table
           AND CAST(strftime('%Y', s.time_id) AS INTEGER) IN (2019, 2020)
    GROUP BY   sales_year, sales_month
),
annual_totals AS (                  -- 2. yearly totals to compute growth
    SELECT sales_year, SUM(usd_sales) AS total_usd_sales
    FROM   monthly_sales
    GROUP  BY sales_year
),
growth AS (                          -- 3. overall 2019->2020 growth rate
    SELECT 
        (t20.total_usd_sales - t19.total_usd_sales) * 1.0 / t19.total_usd_sales AS growth_rate
    FROM (SELECT total_usd_sales FROM annual_totals WHERE sales_year = 2019) t19,
         (SELECT total_usd_sales FROM annual_totals WHERE sales_year = 2020) t20
),
projected_2021 AS (                  -- 4. project each 2020 month into 2021 using the growth rate
    SELECT
        sales_month                                     AS month,
        usd_sales * (1 + (SELECT growth_rate FROM growth)) AS projected_usd
    FROM   monthly_sales
    WHERE  sales_year = 2020
),
ordered_vals AS (                    -- 5. prepare for median calculation
    SELECT
        projected_usd                                AS value,
        ROW_NUMBER() OVER (ORDER BY projected_usd)   AS rn,
        COUNT(*)    OVER ()                          AS cnt
    FROM   projected_2021
)
-- 6. median of the projected average monthly (i.e., per-month) sales for 2021
SELECT ROUND(AVG(value), 4) AS median_projected_avg_monthly_usd_sales
FROM   ordered_vals
WHERE  rn IN ( (cnt + 1) / 2, (cnt + 2) / 2 );