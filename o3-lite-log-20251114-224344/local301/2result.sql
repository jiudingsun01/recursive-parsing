WITH period_sales AS (
    /* 1.  Aggregate total weekly sales for the
          4-weeks BEFORE and 4-weeks AFTER 15-June
          for each of the requested years              */
    SELECT 
        calendar_year                               AS year,
        CASE
            WHEN date(week_date) BETWEEN date(calendar_year || '-05-18')
                                     AND     date(calendar_year || '-06-14')
                 THEN 'pre'                         -- 4 weeks leading up to 15-Jun
            WHEN date(week_date) BETWEEN date(calendar_year || '-06-15')
                                     AND     date(calendar_year || '-07-13')
                 THEN 'post'                        -- 4 weeks following 15-Jun
        END                                         AS period,
        SUM(sales)                                  AS total_sales
    FROM cleaned_weekly_sales
    WHERE calendar_year IN (2018, 2019, 2020)
      AND date(week_date) BETWEEN date(calendar_year || '-05-18')
                              AND date(calendar_year || '-07-13')
    GROUP BY calendar_year,
             period
),
pivot AS (
    /* 2. Pivot pre & post totals onto one row per year */
    SELECT
        year,
        MAX(CASE WHEN period = 'pre'  THEN total_sales END) AS pre_sales,
        MAX(CASE WHEN period = 'post' THEN total_sales END) AS post_sales
    FROM period_sales
    GROUP BY year
)
SELECT
    year,
    pre_sales,
    post_sales,
    ROUND( (post_sales - pre_sales) * 100.0 / pre_sales , 4) AS pct_change
FROM pivot
ORDER BY year;