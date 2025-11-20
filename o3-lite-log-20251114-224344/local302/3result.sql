WITH
-- 12 weeks (84 days) before 15-June-2020
pre AS (
    SELECT *
    FROM cleaned_weekly_sales
    WHERE DATE(week_date) >= DATE('2020-06-15','-84 days')
      AND DATE(week_date)  <  DATE('2020-06-15')
),
-- 12 weeks (84 days) after / including 15-June-2020
post AS (
    SELECT *
    FROM cleaned_weekly_sales
    WHERE DATE(week_date) >= DATE('2020-06-15')
      AND DATE(week_date)  <  DATE('2020-06-15','+84 days')
),
/* aggregate sales for every attribute value in both
   periods and stack them together                      */
all_periods AS (
    /* ---- region ---- */
    SELECT 'region'   AS attr_type, region        AS attr_value, 'pre'  AS period, SUM(sales) AS sales
    FROM pre  GROUP BY region
    UNION ALL
    SELECT 'region',   region,                     'post',              SUM(sales)
    FROM post GROUP BY region

    UNION ALL
    /* ---- platform ---- */
    SELECT 'platform', platform,                  'pre',               SUM(sales)
    FROM pre  GROUP BY platform
    UNION ALL
    SELECT 'platform', platform,                  'post',              SUM(sales)
    FROM post GROUP BY platform

    UNION ALL
    /* ---- age band ---- */
    SELECT 'age_band',  age_band,                 'pre',               SUM(sales)
    FROM pre  GROUP BY age_band
    UNION ALL
    SELECT 'age_band',  age_band,                 'post',              SUM(sales)
    FROM post GROUP BY age_band

    UNION ALL
    /* ---- demographic ---- */
    SELECT 'demographic', demographic,            'pre',               SUM(sales)
    FROM pre  GROUP BY demographic
    UNION ALL
    SELECT 'demographic', demographic,            'post',              SUM(sales)
    FROM post GROUP BY demographic

    UNION ALL
    /* ---- customer type ---- */
    SELECT 'customer_type', customer_type,        'pre',               SUM(sales)
    FROM pre  GROUP BY customer_type
    UNION ALL
    SELECT 'customer_type', customer_type,        'post',              SUM(sales)
    FROM post GROUP BY customer_type
),
/* percentage change for each individual attribute value */
attr_pct AS (
    SELECT
        attr_type,
        attr_value,
        /* % change = (post-pre)/pre * 100 */
        (SUM(CASE WHEN period='post' THEN sales END) -
         SUM(CASE WHEN period='pre'  THEN sales END)
        ) * 100.0 /
        SUM(CASE WHEN period='pre' THEN sales END)         AS pct_change
    FROM all_periods
    GROUP BY attr_type, attr_value
),
/* average % change across all values of each attribute type */
avg_pct AS (
    SELECT
        attr_type,
        ROUND(AVG(pct_change),4) AS avg_pct_change
    FROM attr_pct
    GROUP BY attr_type
)
-- attribute type with the greatest (most negative) impact
SELECT
    attr_type,
    avg_pct_change
FROM avg_pct
ORDER BY avg_pct_change ASC
LIMIT 1;