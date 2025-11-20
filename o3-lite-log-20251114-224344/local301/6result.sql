WITH pre_weeks AS
(
    /* last 4 weeks up to and including 15-June of each year */
    SELECT  calendar_year,
            SUM(sales) AS pre_sales
    FROM   (
            SELECT  calendar_year,
                    sales,
                    ROW_NUMBER() OVER
                      (PARTITION BY calendar_year
                       ORDER BY week_date DESC) AS rn
            FROM    cleaned_weekly_sales
            WHERE   week_date <= printf('%04d-06-15', calendar_year)
           )
    WHERE  rn <= 4
    GROUP BY calendar_year
),
post_weeks AS
(
    /* first 4 weeks after 15-June of each year */
    SELECT  calendar_year,
            SUM(sales) AS post_sales
    FROM   (
            SELECT  calendar_year,
                    sales,
                    ROW_NUMBER() OVER
                      (PARTITION BY calendar_year
                       ORDER BY week_date ASC) AS rn
            FROM    cleaned_weekly_sales
            WHERE   week_date > printf('%04d-06-15', calendar_year)
           )
    WHERE  rn <= 4
    GROUP BY calendar_year
),
combined AS
(
    SELECT  p.calendar_year            AS year,
            p.pre_sales,
            q.post_sales,
            ROUND( (q.post_sales - p.pre_sales) * 100.0 / p.pre_sales , 4) AS pct_change
    FROM    pre_weeks  p
    JOIN    post_weeks q
           ON p.calendar_year = q.calendar_year
    WHERE   p.calendar_year IN (2018, 2019, 2020)
)
SELECT *
FROM   combined
ORDER BY year;