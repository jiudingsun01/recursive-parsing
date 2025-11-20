WITH periods AS (
    /* Tag each record as belonging to the 12-week “before” or “after” window   */
    SELECT
        week_date,
        CASE
            WHEN week_date >= DATE('2020-06-15','-84 days')
                 AND week_date <  DATE('2020-06-15')            THEN 'before'
            WHEN week_date >= DATE('2020-06-15')
                 AND week_date <  DATE('2020-06-15','+84 days') THEN 'after'
        END                                          AS period,
        region,
        platform,
        age_band,
        demographic,
        customer_type,
        sales
    FROM cleaned_weekly_sales
    WHERE week_date >= DATE('2020-06-15','-84 days')
      AND week_date <  DATE('2020-06-15','+84 days')
),
/* Aggregate sales for each attribute value in both periods                     */
aggregated AS (
    /* Region */
    SELECT
        region                                   AS attribute_value,
        'region'                                 AS attribute_type,
        SUM(CASE WHEN period='before' THEN sales ELSE 0 END) AS sales_before,
        SUM(CASE WHEN period='after'  THEN sales ELSE 0 END) AS sales_after
    FROM periods
    GROUP BY region

    UNION ALL
    /* Platform */
    SELECT
        platform, 'platform',
        SUM(CASE WHEN period='before' THEN sales ELSE 0 END),
        SUM(CASE WHEN period='after'  THEN sales ELSE 0 END)
    FROM periods
    GROUP BY platform

    UNION ALL
    /* Age Band */
    SELECT
        age_band, 'age_band',
        SUM(CASE WHEN period='before' THEN sales ELSE 0 END),
        SUM(CASE WHEN period='after'  THEN sales ELSE 0 END)
    FROM periods
    GROUP BY age_band

    UNION ALL
    /* Demographic */
    SELECT
        demographic, 'demographic',
        SUM(CASE WHEN period='before' THEN sales ELSE 0 END),
        SUM(CASE WHEN period='after'  THEN sales ELSE 0 END)
    FROM periods
    GROUP BY demographic

    UNION ALL
    /* Customer Type */
    SELECT
        customer_type, 'customer_type',
        SUM(CASE WHEN period='before' THEN sales ELSE 0 END),
        SUM(CASE WHEN period='after'  THEN sales ELSE 0 END)
    FROM periods
    GROUP BY customer_type
),
/* Percentage change for every single attribute value                           */
pct_change AS (
    SELECT
        attribute_type,
        attribute_value,
        ( (sales_after - sales_before) * 1.0 / sales_before ) * 100 AS pct_change
    FROM aggregated
    WHERE sales_before <> 0             -- avoid division by zero
),
/* Average percentage change for each attribute type                            */
avg_change AS (
    SELECT
        attribute_type,
        AVG(pct_change) AS avg_pct_change
    FROM pct_change
    GROUP BY attribute_type
)
/* Return all attribute types ordered by highest negative impact (lowest avg)   */
SELECT
    attribute_type,
    ROUND(avg_pct_change,4) AS avg_pct_change
FROM avg_change
ORDER BY avg_pct_change ASC;