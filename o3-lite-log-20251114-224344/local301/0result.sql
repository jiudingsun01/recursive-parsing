WITH mid_june_windows AS
(
    /* 1.  Identify every record that falls within the 4-week
           window before or after 15-June of each target year       */
    SELECT
        calendar_year                                       AS year,
        CASE
            /* four weeks (28 days) BEFORE 15-June – exclusive of 15-June */
            WHEN date(week_date) <  date(calendar_year || '-06-15')
             AND date(week_date) >= date(calendar_year || '-06-15','-28 days')
                 THEN 'before'
            /* four weeks (28 days) AFTER (& incl.) 15-June           */
            WHEN date(week_date) >= date(calendar_year || '-06-15')
             AND date(week_date) <  date(calendar_year || '-06-15','+28 days')
                 THEN 'after'
        END                                                   AS period,
        sales
    FROM cleaned_weekly_sales
    WHERE calendar_year IN (2018, 2019, 2020)
      AND date(week_date) >= date(calendar_year || '-06-15','-28 days')
      AND date(week_date) <  date(calendar_year || '-06-15','+28 days')
),
agg AS
(
    /* 2.  Aggregate total sales for the “before” & “after” windows */
    SELECT
        year,
        SUM(CASE WHEN period = 'before' THEN sales END)  AS before_sales,
        SUM(CASE WHEN period = 'after'  THEN sales END)  AS after_sales
    FROM mid_june_windows
    GROUP BY year
)
/* 3.  Calculate the percentage change between the two periods     */
SELECT
    year,
    before_sales,
    after_sales,
    ROUND( (after_sales - before_sales) * 100.0 / before_sales , 4) AS pct_change
FROM agg
ORDER BY year;