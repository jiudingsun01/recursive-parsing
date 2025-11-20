WITH base AS (
    /* bring in only the columns we need */
    SELECT
        calendar_year        AS yr,
        week_date            AS wk_dt,
        sales
    FROM cleaned_weekly_sales
    WHERE calendar_year IN (2018, 2019, 2020)
),
labelled AS (
    /* flag each week as either the 4-week “pre” or “post” window
       centred on 15-June of the same year                           */
    SELECT
        yr,
        CASE
            WHEN date(wk_dt) BETWEEN date(yr || '-06-15', '-28 days')
                                AND     date(yr || '-06-14')
                 THEN 'pre'
            WHEN date(wk_dt) BETWEEN date(yr || '-06-15')
                                AND     date(yr || '-06-15', '+27 days')
                 THEN 'post'
        END                                       AS period_flag,
        sales
    FROM base
    WHERE date(wk_dt) BETWEEN date(yr || '-06-15', '-28 days')
                          AND     date(yr || '-06-15', '+27 days')
),
sums AS (
    /* total sales for each period in each year */
    SELECT
        yr,
        period_flag,
        SUM(sales) AS total_sales
    FROM labelled
    GROUP BY yr, period_flag
)
SELECT
    s.yr                                            AS calendar_year,
    COALESCE(p.total_sales, 0)                      AS sales_pre_4_weeks,
    COALESCE(o.total_sales, 0)                      AS sales_post_4_weeks,
    CASE 
        WHEN p.total_sales = 0 THEN NULL
        ELSE ROUND(
               (o.total_sales - p.total_sales) * 100.0 / p.total_sales,
               4
             )
    END                                             AS pct_change_post_vs_pre
FROM (SELECT DISTINCT yr FROM sums) s
LEFT JOIN sums p ON p.yr = s.yr AND p.period_flag = 'pre'
LEFT JOIN sums o ON o.yr = s.yr AND o.period_flag = 'post'
ORDER BY s.yr;