WITH periods AS (
    /* tag every record as belonging to the 12-weeks “before” or “after” window */
    SELECT
        DATE(week_date)                                   AS week_date ,
        sales ,
        region ,
        platform ,
        age_band ,
        demographic ,
        customer_type ,
        CASE
            WHEN DATE(week_date) <  DATE('2020-06-15')
                 AND DATE(week_date) >= DATE('2020-06-15','-12 weeks')
                 THEN 'before'
            WHEN DATE(week_date) >  DATE('2020-06-15')
                 AND DATE(week_date) <= DATE('2020-06-15','+12 weeks')
                 THEN 'after'
        END                                              AS period
    FROM   cleaned_weekly_sales
    WHERE  DATE(week_date) BETWEEN DATE('2020-06-15','-12 weeks')
                               AND     DATE('2020-06-15','+12 weeks')
      AND  DATE(week_date) <>  DATE('2020-06-15')
),

/* percentage-change for every value of each attribute type */
region_change AS (
    SELECT region AS attr_value,
           SUM(CASE WHEN period='before' THEN sales END) AS before_sales,
           SUM(CASE WHEN period='after'  THEN sales END) AS after_sales
    FROM   periods
    GROUP  BY region
    HAVING before_sales<>0 AND after_sales IS NOT NULL
),  
platform_change AS (
    SELECT platform AS attr_value,
           SUM(CASE WHEN period='before' THEN sales END) AS before_sales,
           SUM(CASE WHEN period='after'  THEN sales END) AS after_sales
    FROM   periods
    GROUP  BY platform
    HAVING before_sales<>0 AND after_sales IS NOT NULL
),  
age_band_change AS (
    SELECT age_band AS attr_value,
           SUM(CASE WHEN period='before' THEN sales END) AS before_sales,
           SUM(CASE WHEN period='after'  THEN sales END) AS after_sales
    FROM   periods
    GROUP  BY age_band
    HAVING before_sales<>0 AND after_sales IS NOT NULL
),  
demographic_change AS (
    SELECT demographic AS attr_value,
           SUM(CASE WHEN period='before' THEN sales END) AS before_sales,
           SUM(CASE WHEN period='after'  THEN sales END) AS after_sales
    FROM   periods
    GROUP  BY demographic
    HAVING before_sales<>0 AND after_sales IS NOT NULL
),  
customer_type_change AS (
    SELECT customer_type AS attr_value,
           SUM(CASE WHEN period='before' THEN sales END) AS before_sales,
           SUM(CASE WHEN period='after'  THEN sales END) AS after_sales
    FROM   periods
    GROUP  BY customer_type
    HAVING before_sales<>0 AND after_sales IS NOT NULL
),

/* average percentage-change across all values of every attribute type */
avg_changes AS (
    SELECT 'region'        AS attribute_type,
           AVG( (after_sales-before_sales)*100.0/before_sales ) AS avg_pct_change
    FROM   region_change
    UNION ALL
    SELECT 'platform',
           AVG( (after_sales-before_sales)*100.0/before_sales )
    FROM   platform_change
    UNION ALL
    SELECT 'age_band',
           AVG( (after_sales-before_sales)*100.0/before_sales )
    FROM   age_band_change
    UNION ALL
    SELECT 'demographic',
           AVG( (after_sales-before_sales)*100.0/before_sales )
    FROM   demographic_change
    UNION ALL
    SELECT 'customer_type',
           AVG( (after_sales-before_sales)*100.0/before_sales )
    FROM   customer_type_change
)

/* final result – every attribute type plus a flag for the worst performer */
SELECT
       attribute_type,
       ROUND(avg_pct_change,4)                          AS avg_pct_change,
       CASE
            WHEN avg_pct_change = (SELECT MIN(avg_pct_change) FROM avg_changes)
            THEN 'highest_negative_impact'
       END                                              AS flag
FROM   avg_changes
ORDER  BY avg_pct_change;