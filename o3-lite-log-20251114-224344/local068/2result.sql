WITH years AS (
    SELECT 2021 AS year UNION ALL
    SELECT 2022 UNION ALL
    SELECT 2023
),
months AS (
    SELECT 4 AS month_num, 'April' AS month_name UNION ALL
    SELECT 5, 'May'  UNION ALL
    SELECT 6, 'June'
),
-- cities inserted per year & month (only Apr–Jun, 2021-2023)
city_counts AS (
    SELECT 
        CAST(strftime('%Y', insert_date) AS INTEGER)  AS year,
        CAST(strftime('%m', insert_date) AS INTEGER)  AS month_num,
        COUNT(*)                                       AS monthly_total
    FROM cities
    WHERE strftime('%Y', insert_date) BETWEEN '2021' AND '2023'
      AND strftime('%m', insert_date) IN ('04','05','06')
    GROUP BY year, month_num
),
-- ensure every (year,month) combination exists
base AS (
    SELECT 
        y.year,
        m.month_num,
        m.month_name,
        COALESCE(cc.monthly_total, 0) AS monthly_total
    FROM years  y
    CROSS JOIN months m
    LEFT JOIN city_counts cc
           ON cc.year = y.year
          AND cc.month_num = m.month_num
),
-- add running totals
running AS (
    SELECT
        year,
        month_num,
        month_name,
        monthly_total,
        SUM(monthly_total) OVER (PARTITION BY month_num ORDER BY year) AS running_total
    FROM base
),
-- add previous-year values (for YoY calculations)
with_prev AS (
    SELECT
        r.*,
        LAG(monthly_total) OVER (PARTITION BY month_num ORDER BY year)  AS prev_monthly_total,
        LAG(running_total) OVER (PARTITION BY month_num ORDER BY year)  AS prev_running_total
    FROM running r
)
SELECT
    year,
    month_name AS month,
    monthly_total,
    running_total,
    CASE
        WHEN prev_monthly_total IS NULL OR prev_monthly_total = 0
        THEN NULL
        ELSE ROUND( (monthly_total - prev_monthly_total) * 100.0 / prev_monthly_total, 4 )
    END AS yoy_monthly_growth_pct,
    CASE
        WHEN prev_running_total IS NULL OR prev_running_total = 0
        THEN NULL
        ELSE ROUND( (running_total - prev_running_total) * 100.0 / prev_running_total, 4 )
    END AS yoy_running_total_growth_pct
FROM with_prev
WHERE year IN (2022, 2023)
ORDER BY year, month_num;