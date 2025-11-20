WITH
-- 1.  Months we are interested in
months(month_num, month_name) AS (
    VALUES ('04','April'),
           ('05','May'),
           ('06','June')
),

-- 2.  Years we need (baseline 2021 + two output years 2022-2023)
years(year) AS (
    VALUES (2021),
           (2022),
           (2023)
),

-- 3.  All combinations of the selected years and months
year_months AS (
    SELECT y.year,
           m.month_num,
           m.month_name
    FROM years y
    CROSS JOIN months m
),

-- 4.  Actual counts of new cities inserted in the chosen months
monthly_counts AS (
    SELECT
        CAST(strftime('%Y', insert_date) AS INTEGER)   AS year,
        strftime('%m', insert_date)                    AS month_num,
        COUNT(*)                                       AS monthly_total
    FROM cities
    WHERE strftime('%m', insert_date) IN ('04','05','06')
      AND CAST(strftime('%Y', insert_date) AS INTEGER) BETWEEN 2021 AND 2023
    GROUP BY year, month_num
),

-- 5.  Combine (so that months with zero new cities still appear)
combined AS (
    SELECT
        ym.year,
        ym.month_num,
        ym.month_name,
        COALESCE(mc.monthly_total, 0) AS monthly_total
    FROM year_months  ym
    LEFT JOIN monthly_counts mc
           ON  ym.year       = mc.year
           AND ym.month_num  = mc.month_num
),

-- 6.  Add running totals (cumulative for each month across years)
with_running AS (
    SELECT
        year,
        month_num,
        month_name,
        monthly_total,
        SUM(monthly_total) OVER (
            PARTITION BY month_num
            ORDER BY year
            ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW
        ) AS running_total
    FROM combined
),

-- 7.  Bring in previous-year values for YoY calculations
final_calc AS (
    SELECT
        year,
        month_num,
        month_name,
        monthly_total,
        running_total,
        LAG(monthly_total)  OVER (PARTITION BY month_num ORDER BY year) AS prev_monthly_total,
        LAG(running_total)  OVER (PARTITION BY month_num ORDER BY year) AS prev_running_total
    FROM with_running
)

-- 8.  Produce requested output (only 2022 & 2023)
SELECT
    year,
    month_name                                        AS month,
    monthly_total                                     AS total_cities_added,
    running_total                                     AS cumulative_running_total,
    CASE
        WHEN prev_monthly_total IS NULL OR prev_monthly_total = 0
        THEN NULL
        ELSE ROUND( (monthly_total - prev_monthly_total) * 100.0 / prev_monthly_total , 4)
    END                                               AS yoy_growth_monthly_pct,
    CASE
        WHEN prev_running_total IS NULL OR prev_running_total = 0
        THEN NULL
        ELSE ROUND( (running_total - prev_running_total) * 100.0 / prev_running_total , 4)
    END                                               AS yoy_growth_running_pct
FROM final_calc
WHERE year IN (2022, 2023)
ORDER BY year, month_num;