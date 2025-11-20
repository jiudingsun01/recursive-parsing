WITH
limits AS (
    SELECT
        date('2020-06-15','-84 day') AS pre_start,
        date('2020-06-14')           AS pre_end,
        date('2020-06-15')           AS post_start,
        date('2020-06-15','+84 day') AS post_end
),
/* ----------------------------------------------------------
   keep required 24-week window and tag every record as pre/post
---------------------------------------------------------- */
periodised AS (
    SELECT
        cws.region,
        cws.platform,
        cws.age_band,
        cws.demographic,
        cws.customer_type,
        cws.sales,
        CASE
            WHEN date(cws.week_date) BETWEEN limits.pre_start AND limits.pre_end   THEN 'pre'
            WHEN date(cws.week_date) BETWEEN limits.post_start AND limits.post_end THEN 'post'
        END AS period
    FROM cleaned_weekly_sales AS cws
    CROSS JOIN limits
    WHERE date(cws.week_date) BETWEEN limits.pre_start AND limits.post_end
),
/* ----------------------------------------------------------
   %-change per attribute value for each attribute type
---------------------------------------------------------- */
region_changes AS (
    SELECT region AS attribute_value,
           SUM(CASE WHEN period='pre'  THEN sales END) AS pre_sales,
           SUM(CASE WHEN period='post' THEN sales END) AS post_sales
    FROM periodised
    GROUP BY region
    HAVING pre_sales>0
),
platform_changes AS (
    SELECT platform AS attribute_value,
           SUM(CASE WHEN period='pre'  THEN sales END) AS pre_sales,
           SUM(CASE WHEN period='post' THEN sales END) AS post_sales
    FROM periodised
    GROUP BY platform
    HAVING pre_sales>0
),
ageband_changes AS (
    SELECT age_band AS attribute_value,
           SUM(CASE WHEN period='pre'  THEN sales END) AS pre_sales,
           SUM(CASE WHEN period='post' THEN sales END) AS post_sales
    FROM periodised
    GROUP BY age_band
    HAVING pre_sales>0
),
demographic_changes AS (
    SELECT demographic AS attribute_value,
           SUM(CASE WHEN period='pre'  THEN sales END) AS pre_sales,
           SUM(CASE WHEN period='post' THEN sales END) AS post_sales
    FROM periodised
    GROUP BY demographic
    HAVING pre_sales>0
),
custtype_changes AS (
    SELECT customer_type AS attribute_value,
           SUM(CASE WHEN period='pre'  THEN sales END) AS pre_sales,
           SUM(CASE WHEN period='post' THEN sales END) AS post_sales
    FROM periodised
    GROUP BY customer_type
    HAVING pre_sales>0
),
/* ----------------------------------------------------------
   average % change for each attribute TYPE
---------------------------------------------------------- */
avg_type_changes AS (
    SELECT 'region' AS attribute_type,
           AVG((post_sales-pre_sales)*100.0/pre_sales) AS avg_pct_change
    FROM region_changes

    UNION ALL
    SELECT 'platform',
           AVG((post_sales-pre_sales)*100.0/pre_sales)
    FROM platform_changes

    UNION ALL
    SELECT 'age_band',
           AVG((post_sales-pre_sales)*100.0/pre_sales)
    FROM ageband_changes

    UNION ALL
    SELECT 'demographic',
           AVG((post_sales-pre_sales)*100.0/pre_sales)
    FROM demographic_changes

    UNION ALL
    SELECT 'customer_type',
           AVG((post_sales-pre_sales)*100.0/pre_sales)
    FROM custtype_changes
)
/* ----------------------------------------------------------
   final output: each attribute type’s avg %-change
   ordered so the highest negative impact appears first
---------------------------------------------------------- */
SELECT
    attribute_type,
    ROUND(avg_pct_change,4) AS avg_percentage_change
FROM   avg_type_changes
ORDER BY avg_pct_change ASC;