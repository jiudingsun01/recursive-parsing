WITH base AS (
    /* 1.  Count how many cities were inserted each April-June of 2021-2023 */
    SELECT
        strftime('%Y', insert_date)                    AS year,
        strftime('%m', insert_date)                    AS month_num,
        CASE strftime('%m', insert_date)
            WHEN '04' THEN 'April'
            WHEN '05' THEN 'May'
            WHEN '06' THEN 'June'
        END                                            AS month,
        COUNT(*)                                       AS monthly_total
    FROM cities
    WHERE strftime('%Y', insert_date) IN ('2021','2022','2023')
      AND strftime('%m', insert_date) IN ('04','05','06')
    GROUP BY year, month_num
),
running_totals AS (
    /* 2.  Cumulative running total for each month across the years */
    SELECT
        year,
        month_num,
        month,
        monthly_total,
        SUM(monthly_total) OVER (PARTITION BY month_num ORDER BY year) AS running_total
    FROM base
),
lagged AS (
    /* 3.  Bring in previous-year values to calculate YoY growth */
    SELECT
        year,
        month_num,
        month,
        monthly_total,
        running_total,
        LAG(monthly_total)  OVER (PARTITION BY month_num ORDER BY year) AS prev_monthly_total,
        LAG(running_total)  OVER (PARTITION BY month_num ORDER BY year) AS prev_running_total
    FROM running_totals
)
SELECT
    year,
    month,
    monthly_total,
    running_total,
    ROUND(
        CASE
            WHEN prev_monthly_total IS NULL OR prev_monthly_total = 0
                THEN NULL
            ELSE ( (monthly_total - prev_monthly_total) * 1.0 / prev_monthly_total ) * 100
        END, 4
    ) AS monthly_yoy_growth_pct,
    ROUND(
        CASE
            WHEN prev_running_total IS NULL OR prev_running_total = 0
                THEN NULL
            ELSE ( (running_total - prev_running_total) * 1.0 / prev_running_total ) * 100
        END, 4
    ) AS running_total_yoy_growth_pct
FROM lagged
WHERE year IN ('2022', '2023')          -- exclude 2021 from final output
ORDER BY year, month_num;