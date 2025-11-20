/*--------------------------------------------------------------------
Analyse the average % change in sales between the 12 weeks
before and after 15-Jun-2020 for each attribute type
--------------------------------------------------------------------*/
WITH
/* 1. Keep only the 24-week window (-84 to +84 days) */
base AS (
    SELECT
        week_date,
        region,
        platform,
        age_band,
        demographic,
        customer_type,
        sales
    FROM cleaned_weekly_sales
    WHERE week_date BETWEEN date('2020-06-15','-84 day')
                        AND date('2020-06-15','+84 day')
),
/* 2. Tag each row as PRE or POST */
base_period AS (
    SELECT
        *,
        CASE WHEN week_date < '2020-06-15' THEN 'pre' ELSE 'post' END AS period
    FROM base
),
/* 3. Aggregate sales for every value of each attribute */
period_sales AS (
    /* ----- region ----- */
    SELECT 'region' AS attribute_type,
           region   AS attribute_value,
           period,
           SUM(sales) AS total_sales
    FROM base_period
    GROUP BY region, period

    UNION ALL
    /* ----- platform ----- */
    SELECT 'platform',
           platform,
           period,
           SUM(sales)
    FROM base_period
    GROUP BY platform, period

    UNION ALL
    /* ----- age_band ----- */
    SELECT 'age_band',
           age_band,
           period,
           SUM(sales)
    FROM base_period
    GROUP BY age_band, period

    UNION ALL
    /* ----- demographic ----- */
    SELECT 'demographic',
           demographic,
           period,
           SUM(sales)
    FROM base_period
    GROUP BY demographic, period

    UNION ALL
    /* ----- customer_type ----- */
    SELECT 'customer_type',
           customer_type,
           period,
           SUM(sales)
    FROM base_period
    GROUP BY customer_type, period
),
/* 4. Pivot pre vs post for each attribute value */
sales_pivot AS (
    SELECT
        attribute_type,
        attribute_value,
        MAX(CASE WHEN period='pre'  THEN total_sales END) AS pre_sales,
        MAX(CASE WHEN period='post' THEN total_sales END) AS post_sales
    FROM period_sales
    GROUP BY attribute_type, attribute_value
),
/* 5. % change for every attribute value */
pct_change AS (
    SELECT
        attribute_type,
        attribute_value,
        (post_sales - pre_sales) * 100.0 / pre_sales AS pct_change
    FROM sales_pivot
    WHERE pre_sales IS NOT NULL
      AND post_sales IS NOT NULL
      AND pre_sales > 0
),
/* 6. Average % change for each attribute TYPE */
avg_change AS (
    SELECT
        attribute_type,
        ROUND(AVG(pct_change),4) AS avg_pct_change
    FROM pct_change
    GROUP BY attribute_type
),
/* 7. Identify the attribute type with the worst (most negative) impact */
ranked AS (
    SELECT
        a.*,
        CASE
            WHEN a.avg_pct_change = (SELECT MIN(avg_pct_change) FROM avg_change)
            THEN 1 ELSE 0
        END AS highest_negative_impact
    FROM avg_change a
)
/* 8. Final result */
SELECT
    attribute_type,
    avg_pct_change,
    highest_negative_impact   -- 1 = highest negative impact
FROM ranked
ORDER BY avg_pct_change;