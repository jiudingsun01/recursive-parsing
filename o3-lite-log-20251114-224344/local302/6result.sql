WITH periods AS (
    /* classify each record into the 12-week PRE or POST window
       around the reference date 2020-06-15 */
    SELECT
        week_date,
        region,
        platform,
        age_band,
        demographic,
        customer_type,
        sales,
        CASE
            WHEN date(week_date) >= date('2020-06-15','-84 days')
                 AND date(week_date) <  date('2020-06-15')            THEN 'pre'
            WHEN date(week_date) >= date('2020-06-15')
                 AND date(week_date) <  date('2020-06-15','+84 days') THEN 'post'
        END AS period
    FROM cleaned_weekly_sales
),
/* keep only rows that fall into either window */
relevant AS (
    SELECT *
    FROM periods
    WHERE period IS NOT NULL
),
/* reshape the data so that every attribute value is on its own row,
   tagged with its attribute type (region, platform, etc.) */
attrib_sales AS (
    SELECT 'region'       AS attr_type , region       AS attr_value , period , SUM(sales) AS total_sales
    FROM relevant
    WHERE region IS NOT NULL
    GROUP BY region, period
    UNION ALL
    SELECT 'platform'     , platform     , period , SUM(sales)
    FROM relevant
    WHERE platform IS NOT NULL
    GROUP BY platform, period
    UNION ALL
    SELECT 'age_band'     , age_band     , period , SUM(sales)
    FROM relevant
    WHERE age_band IS NOT NULL
    GROUP BY age_band, period
    UNION ALL
    SELECT 'demographic'  , demographic  , period , SUM(sales)
    FROM relevant
    WHERE demographic IS NOT NULL
    GROUP BY demographic, period
    UNION ALL
    SELECT 'customer_type', customer_type, period , SUM(sales)
    FROM relevant
    WHERE customer_type IS NOT NULL
    GROUP BY customer_type, period
),
/* get PRE and POST totals for every attribute value */
pre_post AS (
    SELECT
        attr_type,
        attr_value,
        SUM(CASE WHEN period='pre'  THEN total_sales END) AS pre_sales,
        SUM(CASE WHEN period='post' THEN total_sales END) AS post_sales
    FROM attrib_sales
    GROUP BY attr_type, attr_value
    HAVING pre_sales > 0        -- ensure we can calculate % change
),
/* percentage change for each attribute value */
pct_change AS (
    SELECT
        attr_type,
        attr_value,
        (post_sales - pre_sales) * 100.0 / pre_sales AS pct_change
    FROM pre_post
),
/* average percentage change across all values within each attribute type */
avg_change_by_type AS (
    SELECT
        attr_type,
        AVG(pct_change) AS avg_pct_change
    FROM pct_change
    GROUP BY attr_type
)
/* return the attribute type with the greatest negative impact (lowest average % change) */
SELECT
    attr_type        AS attribute_with_highest_negative_impact,
    avg_pct_change   AS average_percentage_change
FROM avg_change_by_type
ORDER BY avg_pct_change ASC
LIMIT 1;