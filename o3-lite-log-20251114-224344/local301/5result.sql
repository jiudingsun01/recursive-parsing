WITH period_classification AS (
    /* 1.  Select the 2018-2020 weekly records and label each of them as
          “before” (the 4 weeks prior to 15 June) or “after”
          (the 4 weeks starting 15 June, inclusive). */
    SELECT
        calendar_year,
        week_date,
        sales,
        CASE
            /* four weeks (28 days) BEFORE 15 June – ending 14 June             */
            WHEN date(week_date) >= date(calendar_year || '-06-15', '-28 days')
             AND date(week_date)  < date(calendar_year || '-06-15')  THEN 'before'

            /* four weeks (28 days) AFTER/including 15 June – ending 12 July    */
            WHEN date(week_date) >= date(calendar_year || '-06-15')
             AND date(week_date)  < date(calendar_year || '-06-15', '+28 days') THEN 'after'
        END AS period
    FROM cleaned_weekly_sales
    WHERE calendar_year IN (2018, 2019, 2020)
),
sums AS (
    /* 2.  Sum weekly sales in each period for every year. */
    SELECT
        calendar_year,
        SUM(CASE WHEN period = 'before' THEN sales END) AS before_sales,
        SUM(CASE WHEN period = 'after'  THEN sales END) AS after_sales
    FROM period_classification
    WHERE period IS NOT NULL               -- keep only labelled weeks
    GROUP BY calendar_year
)
SELECT
    calendar_year                                    AS year,
    ROUND(
        (after_sales - before_sales) * 100.0
        / NULLIF(before_sales, 0),                   -- avoid division by zero
        4
    )                                                AS pct_change_after_vs_before
FROM sums
ORDER BY calendar_year;