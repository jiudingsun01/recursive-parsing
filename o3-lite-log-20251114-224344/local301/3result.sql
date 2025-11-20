WITH periods AS (
    SELECT 2018 AS yr UNION ALL
    SELECT 2019 UNION ALL
    SELECT 2020
),
pre_sales AS (
    SELECT 
        p.yr,
        SUM(c."sales") AS pre_sales
    FROM periods p
    JOIN "cleaned_weekly_sales" c
      ON DATE(c."week_date") >= DATE(p.yr || '-06-15', '-28 days')
     AND DATE(c."week_date") <  DATE(p.yr || '-06-15')
    GROUP BY p.yr
),
post_sales AS (
    SELECT 
        p.yr,
        SUM(c."sales") AS post_sales
    FROM periods p
    JOIN "cleaned_weekly_sales" c
      ON DATE(c."week_date") >= DATE(p.yr || '-06-15')
     AND DATE(c."week_date") <  DATE(p.yr || '-06-15', '+28 days')
    GROUP BY p.yr
)
SELECT
    pre.yr AS year,
    pre.pre_sales,
    post.post_sales,
    ROUND( (post.post_sales - pre.pre_sales) * 100.0 / pre.pre_sales , 4) AS pct_change
FROM pre_sales pre
JOIN post_sales post USING (yr)
ORDER BY year;