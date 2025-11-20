WITH  months(mnth_num, month_name) AS (
        VALUES ('04','April'),
               ('05','May'),
               ('06','June')
     ),
     years(yr) AS (
        VALUES (2021),
               (2022),
               (2023)
     ),

/* every combination of April-June for 2021-2023 */
     year_month AS (
        SELECT yr AS year,
               mnth_num,
               month_name
        FROM years
        CROSS JOIN months
     ),

/* number of new cities inserted in each (year,month) */
     monthly_counts AS (
        SELECT  ym.year,
                ym.mnth_num,
                ym.month_name,
                COALESCE(COUNT(c.city_id),0) AS monthly_total
        FROM   year_month  ym
        LEFT JOIN cities   c
               ON CAST(strftime('%Y', c.insert_date) AS INTEGER) = ym.year
              AND strftime('%m', c.insert_date)              = ym.mnth_num
        GROUP BY ym.year, ym.mnth_num, ym.month_name
     ),

/* running cumulative total for that specific month across the years */
     running AS (
        SELECT  year,
                month_name,
                mnth_num,
                monthly_total,
                SUM(monthly_total) OVER (PARTITION BY mnth_num
                                         ORDER BY year
                                         ROWS BETWEEN UNBOUNDED PRECEDING
                                                  AND CURRENT ROW) AS running_total
        FROM    monthly_counts
     ),

/* bring in previous-year values to compute growth rates */
     growth AS (
        SELECT  year,
                month_name,
                monthly_total,
                running_total,
                LAG(monthly_total)  OVER (PARTITION BY mnth_num ORDER BY year) AS prev_month_total,
                LAG(running_total)  OVER (PARTITION BY mnth_num ORDER BY year) AS prev_running_total
        FROM    running
     )

SELECT  year,
        month_name                              AS month,
        monthly_total                           AS month_total,
        running_total,
        ROUND(
              CASE
                   WHEN prev_month_total  IS NOT NULL
                    AND prev_month_total <> 0
                   THEN (monthly_total - prev_month_total) * 100.0 / prev_month_total
              END , 4)                          AS yoy_monthly_growth_percent,
        ROUND(
              CASE
                   WHEN prev_running_total IS NOT NULL
                    AND prev_running_total <> 0
                   THEN (running_total - prev_running_total) * 100.0 / prev_running_total
              END , 4)                          AS yoy_running_growth_percent
FROM    growth
WHERE   year IN (2022, 2023)
ORDER BY year,
         CASE month_name
              WHEN 'April' THEN 4
              WHEN 'May'   THEN 5
              WHEN 'June'  THEN 6
         END;