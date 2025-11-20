WITH interest_ratio AS (           -- 1. calc composition / index_value for every interest each month
    SELECT
        month_year,
        interest_id,
        composition / NULLIF(index_value,0)     AS avg_comp
    FROM interest_metrics
    WHERE (CAST(substr(month_year,4,4) AS INTEGER) * 100 
           + CAST(substr(month_year,1,2) AS INTEGER)) 
          BETWEEN 201809 AND 201908              -- Sep-2018 … Aug-2019
),

top_interest_per_month AS (        -- 2. keep only the highest avg_comp per month
    SELECT
        month_year,
        interest_id,
        avg_comp                           AS max_index_comp,
        ROW_NUMBER() OVER (PARTITION BY month_year 
                           ORDER BY avg_comp DESC) AS rn
    FROM interest_ratio
),

monthly_top AS (                   -- 3. add interest names
    SELECT
        t.month_year,
        COALESCE(i.interest_name,'Unknown') AS interest_name,
        t.max_index_comp
    FROM   top_interest_per_month t
    JOIN   interest_map i
      ON   i.id = t.interest_id
    WHERE  t.rn = 1
),

enriched AS (                       -- 4. add 3-month rolling avg + lags
    SELECT
        month_year,
        interest_name,
        ROUND(max_index_comp,4)                                AS max_index_comp,
        ROUND(AVG(max_index_comp) OVER (
                 ORDER BY date(substr(month_year,4,4)||'-'||substr(month_year,1,2)||'-01')
                 ROWS BETWEEN 2 PRECEDING AND CURRENT ROW
             ),4)                                              AS rolling_avg_3m,
        LAG(interest_name,1) OVER (
                 ORDER BY date(substr(month_year,4,4)||'-'||substr(month_year,1,2)||'-01')
             )                                                 AS prev1_interest_name,
        ROUND(LAG(max_index_comp,1) OVER (
                 ORDER BY date(substr(month_year,4,4)||'-'||substr(month_year,1,2)||'-01')
             ),4)                                              AS prev1_max_index_comp,
        LAG(interest_name,2) OVER (
                 ORDER BY date(substr(month_year,4,4)||'-'||substr(month_year,1,2)||'-01')
             )                                                 AS prev2_interest_name,
        ROUND(LAG(max_index_comp,2) OVER (
                 ORDER BY date(substr(month_year,4,4)||'-'||substr(month_year,1,2)||'-01')
             ),4)                                              AS prev2_max_index_comp
    FROM   monthly_top
)

SELECT
    month_year                     AS date,
    interest_name,
    max_index_comp                 AS max_index_composition,
    rolling_avg_3m                 AS rolling_average_3m,
    prev1_interest_name,
    prev1_max_index_comp           AS prev1_max_index_composition,
    prev2_interest_name,
    prev2_max_index_comp           AS prev2_max_index_composition
FROM enriched
ORDER BY date(substr(month_year,4,4)||'-'||substr(month_year,1,2)||'-01');