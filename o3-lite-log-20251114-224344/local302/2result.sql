WITH date_bounds AS (
    /* 12 weeks (84 days) before and after the pivot date */
    SELECT 
        date('2020-06-15','-84 day') AS start_before,
        date('2020-06-15')          AS pivot_date,
        date('2020-06-15','+84 day') AS end_after
),

/* Keep only the 24-week window around 15-Jun-2020 and tag each record
   as belonging to the “before” or “after” period                        */
filtered AS (
    SELECT
        region,
        platform,
        age_band,
        demographic,
        customer_type,
        sales,
        CASE
            WHEN date(week_date) < (SELECT pivot_date FROM date_bounds)
                 AND date(week_date) >= (SELECT start_before FROM date_bounds) THEN 'before'
            WHEN date(week_date) > (SELECT pivot_date FROM date_bounds)
                 AND date(week_date) <= (SELECT end_after FROM date_bounds) THEN 'after'
        END AS period
    FROM cleaned_weekly_sales
),
window_24_weeks AS (
    SELECT *
    FROM filtered
    WHERE period IS NOT NULL                    -- only 12w before / 12w after
),

/* Sum sales for each attribute value in the before vs after windows     */
value_sums AS (
    SELECT 'region'        AS attribute_type,
           region          AS attribute_value,
           SUM(CASE WHEN period='before' THEN sales END) AS before_sales,
           SUM(CASE WHEN period='after'  THEN sales END) AS after_sales
    FROM   window_24_weeks
    GROUP  BY region

    UNION ALL
    SELECT 'platform',     platform,
           SUM(CASE WHEN period='before' THEN sales END),
           SUM(CASE WHEN period='after'  THEN sales END)
    FROM   window_24_weeks
    GROUP  BY platform

    UNION ALL
    SELECT 'age_band',     age_band,
           SUM(CASE WHEN period='before' THEN sales END),
           SUM(CASE WHEN period='after'  THEN sales END)
    FROM   window_24_weeks
    GROUP  BY age_band

    UNION ALL
    SELECT 'demographic',  demographic,
           SUM(CASE WHEN period='before' THEN sales END),
           SUM(CASE WHEN period='after'  THEN sales END)
    FROM   window_24_weeks
    GROUP  BY demographic

    UNION ALL
    SELECT 'customer_type', customer_type,
           SUM(CASE WHEN period='before' THEN sales END),
           SUM(CASE WHEN period='after'  THEN sales END)
    FROM   window_24_weeks
    GROUP  BY customer_type
),

/* Compute percentage change for each attribute value                    */
value_changes AS (
    SELECT
        attribute_type,
        attribute_value,
        before_sales,
        after_sales,
        (CAST(after_sales - before_sales AS REAL) / before_sales) * 100.0 AS pct_change
    FROM   value_sums
    WHERE  before_sales IS NOT NULL 
       AND after_sales  IS NOT NULL 
       AND before_sales <> 0
),

/* Average percentage change per attribute type                          */
avg_changes AS (
    SELECT
        attribute_type,
        ROUND(AVG(pct_change), 4) AS avg_pct_change
    FROM   value_changes
    GROUP  BY attribute_type
),

/* Rank to find the greatest negative (lowest) average change            */
ranked AS (
    SELECT 
        attribute_type,
        avg_pct_change,
        RANK() OVER (ORDER BY avg_pct_change ASC) AS rnk
    FROM   avg_changes
)

/* Return the attribute type with the highest negative impact            */
SELECT 
    attribute_type,
    avg_pct_change
FROM   ranked
WHERE  rnk = 1;