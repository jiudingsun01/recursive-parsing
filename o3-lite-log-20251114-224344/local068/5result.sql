WITH filtered AS (
    -- keep only April, May, June for the years 2021-2023
    SELECT
        strftime('%Y', insert_date) AS year,
        strftime('%m', insert_date) AS month_num
    FROM cities
    WHERE insert_date >= '2021-01-01'
      AND insert_date <  '2024-01-01'
      AND strftime('%m', insert_date) IN ('04', '05', '06')
),
monthly_counts AS (
    -- cities added each month of each year
    SELECT
        year,
        month_num,
        COUNT(*) AS monthly_total
    FROM filtered
    GROUP BY year, month_num
),
running_totals AS (
    -- add running totals and prior-year figures for YoY calculations
    SELECT
        mc.year,
        mc.month_num,
        mc.monthly_total,
        (
          SELECT SUM(mc2.monthly_total)
          FROM monthly_counts mc2
          WHERE mc2.month_num = mc.month_num
            AND CAST(mc2.year AS INT) <= CAST(mc.year AS INT)
        ) AS running_total,
        (
          SELECT mc_prev.monthly_total
          FROM monthly_counts mc_prev
          WHERE mc_prev.month_num = mc.month_num
            AND CAST(mc_prev.year AS INT) = CAST(mc.year AS INT) - 1
        ) AS prev_monthly,
        (
          SELECT SUM(mc2.monthly_total)
          FROM monthly_counts mc2
          WHERE mc2.month_num = mc.month_num
            AND CAST(mc2.year AS INT) <= CAST(mc.year AS INT) - 1
        ) AS prev_running
    FROM monthly_counts mc
)
SELECT
    CAST(year AS INT)                         AS year,
    CASE month_num
         WHEN '04' THEN 'April'
         WHEN '05' THEN 'May'
         WHEN '06' THEN 'June'
    END                                        AS month,
    monthly_total                              AS monthly_total,
    running_total                              AS running_total,
    ROUND(
        CASE
            WHEN prev_monthly IS NULL OR prev_monthly = 0 THEN NULL
            ELSE (monthly_total - prev_monthly) * 100.0 / prev_monthly
        END, 4)                                AS yoy_monthly_growth_pct,
    ROUND(
        CASE
            WHEN prev_running IS NULL OR prev_running = 0 THEN NULL
            ELSE (running_total - prev_running) * 100.0 / prev_running
        END, 4)                                AS yoy_running_growth_pct
FROM running_totals
WHERE CAST(year AS INT) IN (2022, 2023)
ORDER BY year, month_num;