WITH pre_weeks AS (
    /* 4 weeks leading up to (but not including) 15 June of each year */
    SELECT
        calendar_year                                   AS yr,
        sales,
        ROW_NUMBER() OVER (
            PARTITION BY calendar_year
            ORDER BY DATE(week_date) DESC               /* closest weeks first */
        )                                               AS rn
    FROM cleaned_weekly_sales
    WHERE calendar_year IN (2018, 2019, 2020)
      AND DATE(week_date) < DATE(calendar_year || '-06-15')
),
post_weeks AS (
    /* 4 weeks from (and including) 15 June onward */
    SELECT
        calendar_year                                   AS yr,
        sales,
        ROW_NUMBER() OVER (
            PARTITION BY calendar_year
            ORDER BY DATE(week_date) ASC                /* earliest weeks first */
        )                                               AS rn
    FROM cleaned_weekly_sales
    WHERE calendar_year IN (2018, 2019, 2020)
      AND DATE(week_date) >= DATE(calendar_year || '-06-15')
),
pre_totals AS (
    SELECT
        yr,
        SUM(sales) AS pre_sales
    FROM pre_weeks
    WHERE rn <= 4                                       /* take only 4 weeks */
    GROUP BY yr
),
post_totals AS (
    SELECT
        yr,
        SUM(sales) AS post_sales
    FROM post_weeks
    WHERE rn <= 4                                       /* take only 4 weeks */
    GROUP BY yr
)
SELECT
    p.yr                                   AS year,
    ROUND( (pt.post_sales - p.pre_sales) * 100.0 / p.pre_sales , 4) AS pct_change
FROM pre_totals   p
JOIN post_totals  pt
  ON p.yr = pt.yr
ORDER BY year;