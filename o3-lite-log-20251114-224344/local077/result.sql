WITH filtered AS (
    /* 1. keep the required period and work out the composition / index_value     */
    SELECT
        im.month_year,
        CAST(im._year AS INTEGER)  AS year,
        CAST(im._month AS INTEGER) AS month,
        im.interest_id,
        (im.composition * 1.0 / im.index_value)         AS comp_ratio
    FROM interest_metrics im
    WHERE (im._year  = 2018 AND im._month BETWEEN 9  AND 12)
       OR (im._year  = 2019 AND im._month BETWEEN 1  AND 8)
),
interest_monthly AS (
    /* 2. average the ratio for every interest-month (normally only one row)     */
    SELECT
        f.month_year,
        f.year,
        f.month,
        f.interest_id,
        AVG(f.comp_ratio)                           AS avg_comp
    FROM filtered f
    GROUP BY f.month_year, f.year, f.month, f.interest_id
),
with_names AS (
    /* 3. bring in the interest names                                             */
    SELECT
        m.*,
        i.interest_name
    FROM interest_monthly m
    LEFT JOIN interest_map i
           ON i.id = m.interest_id
),
ranked AS (
    /* 4. for every month find the interest that has the highest avg_comp         */
    SELECT
        wn.*,
        ROW_NUMBER() OVER (PARTITION BY year, month
                           ORDER BY avg_comp DESC)          AS rn
    FROM with_names wn
),
monthly_top AS (
    /* 5. keep only the top ranked interest for each month                       */
    SELECT
        month_year,
        year,
        month,
        interest_name,
        ROUND(avg_comp, 4)                              AS max_index_comp
    FROM ranked
    WHERE rn = 1
),
rolling_calc AS (
    /* 6. compute 3-month rolling average and pull previous two month winners    */
    SELECT
        mt.month_year                                   AS date,
        mt.interest_name,
        mt.max_index_comp,
        ROUND(AVG(mt.max_index_comp)
              OVER (ORDER BY mt.year, mt.month
                    ROWS BETWEEN 2 PRECEDING AND CURRENT ROW), 4) AS rolling_avg,
        LAG(mt.interest_name, 1) OVER (ORDER BY mt.year, mt.month)  AS interest_1_month_ago,
        LAG(mt.max_index_comp, 1) OVER (ORDER BY mt.year, mt.month) AS max_index_comp_1_month_ago,
        LAG(mt.interest_name, 2) OVER (ORDER BY mt.year, mt.month)  AS interest_2_months_ago,
        LAG(mt.max_index_comp, 2) OVER (ORDER BY mt.year, mt.month) AS max_index_comp_2_months_ago
    FROM monthly_top mt
)
SELECT
    date,
    interest_name,
    max_index_comp          AS max_index_composition,
    rolling_avg,
    interest_1_month_ago,
    max_index_comp_1_month_ago,
    interest_2_months_ago,
    max_index_comp_2_months_ago
FROM rolling_calc
ORDER BY date;