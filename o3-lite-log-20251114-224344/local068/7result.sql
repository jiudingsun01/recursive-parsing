WITH month_names AS (
    SELECT '04' AS month_num, 'April' AS month_name UNION ALL
    SELECT '05',               'May'               UNION ALL
    SELECT '06',               'June'
),

-- 1.  Monthly totals for April-June, 2021-2023
month_counts AS (
    SELECT
        CAST(strftime('%Y', insert_date) AS INTEGER) AS year,
        strftime('%m', insert_date)                  AS month_num,
        COUNT(*)                                     AS monthly_total
    FROM cities
    WHERE strftime('%m', insert_date) IN ('04','05','06')
      AND CAST(strftime('%Y', insert_date) AS INTEGER) BETWEEN 2021 AND 2023
    GROUP BY year, month_num
),

-- 2.  Attach month names
month_counts_named AS (
    SELECT mc.*, mn.month_name
    FROM month_counts mc
    JOIN month_names mn USING (month_num)
),

-- 3.  Cumulative running total for each month across years
running_totals AS (
    SELECT
        a.year,
        a.month_num,
        a.month_name,
        a.monthly_total,
        (
            SELECT SUM(b.monthly_total)
            FROM month_counts b
            WHERE b.month_num = a.month_num
              AND b.year <= a.year
        ) AS running_total
    FROM month_counts_named a
),

-- 4.  Year-over-year growth calculations
growths AS (
    SELECT
        r.year,
        r.month_name,
        r.monthly_total,
        r.running_total,
        CASE
            WHEN p.monthly_total IS NULL OR p.monthly_total = 0
                 THEN NULL
            ELSE ROUND(
                 (r.monthly_total - p.monthly_total) * 100.0 / p.monthly_total,
                 4
            )
        END AS monthly_growth_percent,
        CASE
            WHEN p.running_total IS NULL OR p.running_total = 0
                 THEN NULL
            ELSE ROUND(
                 (r.running_total - p.running_total) * 100.0 / p.running_total,
                 4
            )
        END AS running_growth_percent
    FROM running_totals r
    LEFT JOIN running_totals p
           ON p.month_num = r.month_num
          AND p.year      = r.year - 1          -- previous year
)

-- 5.  Final output (only 2022 & 2023)
SELECT
    year,
    month_name,
    monthly_total,
    running_total,
    monthly_growth_percent,
    running_growth_percent
FROM growths
WHERE year IN (2022, 2023)
ORDER BY
    year,
    CASE month_name
        WHEN 'April' THEN 4
        WHEN 'May'   THEN 5
        WHEN 'June'  THEN 6
    END;