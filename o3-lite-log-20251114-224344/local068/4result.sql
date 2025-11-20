WITH base AS (
    /* 1.  Count new cities inserted in Apr-Jun of each year 2021-2023 */
    SELECT
        CAST(strftime('%Y', "insert_date") AS INTEGER)      AS year,
        strftime('%m', "insert_date")                       AS month_num,
        COUNT(*)                                            AS month_total
    FROM cities
    WHERE strftime('%Y', "insert_date") BETWEEN '2021' AND '2023'
      AND strftime('%m', "insert_date") IN ('04','05','06')
    GROUP BY year, month_num
), running1 AS (
    /* 2.  Running total for each month across years */
    SELECT
        year,
        month_num,
        month_total,
        SUM(month_total) OVER (
            PARTITION BY month_num
            ORDER BY year
            ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW
        )                                                   AS running_total
    FROM base
), running2 AS (
    /* 3.  Bring in previous-year values for YoY calculations */
    SELECT
        year,
        month_num,
        month_total,
        running_total,
        LAG(month_total)   OVER (PARTITION BY month_num ORDER BY year) AS prev_month_total,
        LAG(running_total) OVER (PARTITION BY month_num ORDER BY year) AS prev_running_total
    FROM running1
), final AS (
    /* 4.  Calculate YoY growth percentages */
    SELECT
        year,
        CASE month_num
             WHEN '04' THEN 'April'
             WHEN '05' THEN 'May'
             WHEN '06' THEN 'June'
        END                                                AS month,
        month_total                                        AS cities_added_this_month,
        running_total                                      AS cumulative_running_total,
        CASE
            WHEN prev_month_total IS NOT NULL
                 AND prev_month_total <> 0
            THEN ROUND( (month_total - prev_month_total) * 100.0 / prev_month_total , 4)
        END                                                AS yoy_month_growth_pct,
        CASE
            WHEN prev_running_total IS NOT NULL
                 AND prev_running_total <> 0
            THEN ROUND( (running_total - prev_running_total) * 100.0 / prev_running_total , 4)
        END                                                AS yoy_running_growth_pct
    FROM running2
)
SELECT
    year,
    month,
    cities_added_this_month,
    cumulative_running_total,
    yoy_month_growth_pct,
    yoy_running_growth_pct
FROM final
WHERE year IN (2022, 2023)
ORDER BY year,
         CASE month WHEN 'April' THEN 4 WHEN 'May' THEN 5 ELSE 6 END;