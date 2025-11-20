WITH periods AS (
    /* tag every record as either the 12-weeks “before” or “after” 15-Jun-2020 */
    SELECT
        week_date,
        CASE
            WHEN date(week_date) >= date('2020-06-15','-84 days')
                 AND date(week_date)  < '2020-06-15'                    THEN 'before'
            WHEN date(week_date) >= '2020-06-15'
                 AND date(week_date) <= date('2020-06-15','+83 days')   THEN 'after'
        END                               AS period,
        region,
        platform,
        age_band,
        demographic,
        customer_type,
        sales
    FROM "cleaned_weekly_sales"
    WHERE date(week_date) BETWEEN date('2020-06-15','-84 days')
                              AND     date('2020-06-15','+83 days')
),
/* aggregate “before” and “after” sales for every value of each attribute type */
agg AS (
    SELECT region        AS attr_value, 'region'        AS attr_type,
           SUM(CASE WHEN period='before' THEN sales END) AS sales_before,
           SUM(CASE WHEN period='after'  THEN sales END) AS sales_after
    FROM periods GROUP BY region

    UNION ALL
    SELECT platform      AS attr_value, 'platform',     
           SUM(CASE WHEN period='before' THEN sales END),
           SUM(CASE WHEN period='after'  THEN sales END)
    FROM periods GROUP BY platform

    UNION ALL
    SELECT age_band      AS attr_value, 'age_band',     
           SUM(CASE WHEN period='before' THEN sales END),
           SUM(CASE WHEN period='after'  THEN sales END)
    FROM periods GROUP BY age_band

    UNION ALL
    SELECT demographic   AS attr_value, 'demographic',  
           SUM(CASE WHEN period='before' THEN sales END),
           SUM(CASE WHEN period='after'  THEN sales END)
    FROM periods GROUP BY demographic

    UNION ALL
    SELECT customer_type AS attr_value, 'customer_type',
           SUM(CASE WHEN period='before' THEN sales END),
           SUM(CASE WHEN period='after'  THEN sales END)
    FROM periods GROUP BY customer_type
),
/* percentage change for each individual attribute value */
pct_change AS (
    SELECT
        attr_type,
        attr_value,
        (sales_after - sales_before) * 100.0 / sales_before AS pct_chg
    FROM agg
    WHERE sales_before > 0            -- safeguard against division-by-zero
),
/* average percentage change per attribute type */
avg_change AS (
    SELECT
        attr_type,
        AVG(pct_chg) AS avg_pct_change
    FROM pct_change
    GROUP BY attr_type
)
/* final output – average % change per attribute type, ordered so the
   most negative impact (largest drop) is shown first */
SELECT
    attr_type,
    ROUND(avg_pct_change,4) AS avg_pct_change
FROM avg_change
ORDER BY avg_pct_change ASC;