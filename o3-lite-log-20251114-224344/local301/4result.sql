WITH period_sales AS (
    SELECT
        calendar_year AS year,
        CASE
            WHEN date(week_date) >= date(calendar_year || '-06-15', '-28 days')
             AND date(week_date) <  date(calendar_year || '-06-15')
                THEN 'before'
            WHEN date(week_date) >= date(calendar_year || '-06-15')
             AND date(week_date) <  date(calendar_year || '-06-15', '+28 days')
                THEN 'after'
        END AS period,
        SUM(sales) AS sales
    FROM cleaned_weekly_sales
    WHERE calendar_year IN (2018, 2019, 2020)
      AND date(week_date) >= date(calendar_year || '-06-15', '-28 days')
      AND date(week_date) <  date(calendar_year || '-06-15', '+28 days')
    GROUP BY calendar_year,
             CASE
                 WHEN date(week_date) >= date(calendar_year || '-06-15', '-28 days')
                  AND date(week_date) <  date(calendar_year || '-06-15')
                     THEN 'before'
                 WHEN date(week_date) >= date(calendar_year || '-06-15')
                  AND date(week_date) <  date(calendar_year || '-06-15', '+28 days')
                     THEN 'after'
             END
),
pivoted AS (
    SELECT
        year,
        MAX(CASE WHEN period = 'before' THEN sales END) AS sales_before,
        MAX(CASE WHEN period = 'after'  THEN sales END) AS sales_after
    FROM period_sales
    GROUP BY year
)
SELECT
    year,
    sales_before,
    sales_after,
    ROUND( (sales_after - sales_before) * 100.0 / sales_before , 4) AS pct_change
FROM pivoted
ORDER BY year;