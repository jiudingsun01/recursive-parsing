WITH
-- reference months we care about
month_ref AS (
    SELECT '04' AS month_num, 'April' AS month_name UNION ALL
    SELECT '05',           'May'            UNION ALL
    SELECT '06',           'June'
),
-- reference years (baseline 2021 + the two output years)
year_ref AS (
    SELECT 2021 AS year UNION ALL
    SELECT 2022        UNION ALL
    SELECT 2023
),
-- full grid of every year / month we need
grid AS (
    SELECT y.year,
           m.month_num,
           m.month_name
    FROM year_ref y
    CROSS JOIN month_ref m
),
-- every city insertion that happened in the target months/years
city_months AS (
    SELECT
        CAST(strftime('%Y', insert_date) AS INTEGER) AS year,
        strftime('%m', insert_date)                   AS month_num
    FROM cities
    WHERE strftime('%m', insert_date) IN ('04','05','06')
      AND CAST(strftime('%Y', insert_date) AS INTEGER) BETWEEN 2021 AND 2023
),
-- monthly counts, filling missing (year,month) with 0
monthly_counts AS (
    SELECT
        g.year,
        g.month_num,
        g.month_name,
        COALESCE(COUNT(cm.year), 0) AS monthly_total
    FROM grid g
    LEFT JOIN city_months cm
           ON cm.year      = g.year
          AND cm.month_num = g.month_num
    GROUP BY g.year, g.month_num, g.month_name
),
-- cumulative running total for each month across years
running AS (
    SELECT
        year,
        month_num,
        month_name,
        monthly_total,
        SUM(monthly_total) OVER (PARTITION BY month_num ORDER BY year) AS running_total
    FROM monthly_counts
),
-- bring in previous-year values to compute YoY growth percentages
with_prev AS (
    SELECT
        r.*,
        LAG(monthly_total)  OVER (PARTITION BY month_num ORDER BY year) AS prev_monthly_total,
        LAG(running_total)  OVER (PARTITION BY month_num ORDER BY year) AS prev_running_total
    FROM running r
)
SELECT
    year,
    month_name                     AS month,
    monthly_total,
    running_total,
    ROUND(
        CASE
            WHEN prev_monthly_total IS NULL OR prev_monthly_total = 0 THEN NULL
            ELSE ( (monthly_total - prev_monthly_total) * 100.0 / prev_monthly_total )
        END, 4
    )                              AS yoy_growth_monthly_pct,
    ROUND(
        CASE
            WHEN prev_running_total IS NULL OR prev_running_total = 0 THEN NULL
            ELSE ( (running_total - prev_running_total) * 100.0 / prev_running_total )
        END, 4
    )                              AS yoy_growth_running_pct
FROM with_prev
WHERE year IN (2022, 2023)              -- show only the required years
ORDER BY year, month_num;