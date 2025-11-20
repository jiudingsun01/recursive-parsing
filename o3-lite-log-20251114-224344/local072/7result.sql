WITH jan_data AS (              -- 1.  All city rows inserted in January 2022
    SELECT 
        city_id,
        city_name,
        capital,
        country_code_2,
        DATE(insert_date) AS dt
    FROM cities
    WHERE insert_date BETWEEN '2022-01-01' AND '2022-01-31'
),  
country_days AS (               -- 2. Countries that have data on 9 distinct January days
    SELECT 
        country_code_2,
        COUNT(DISTINCT dt) AS day_cnt
    FROM jan_data
    GROUP BY country_code_2
    HAVING day_cnt = 9
),  
target_country AS (             -- 3.  The single country that matches the above criterion
    SELECT country_code_2
    FROM country_days
    LIMIT 1
),  
country_jan AS (                -- 4.  All January rows for the target country
    SELECT jd.*
    FROM jan_data AS jd
    JOIN target_country tc
      ON jd.country_code_2 = tc.country_code_2
),  
ordered_dates AS (              -- 5.  Distinct January dates, ordered, for consecutive-day logic
    SELECT 
        DISTINCT dt,
        ROW_NUMBER() OVER (ORDER BY dt)        AS rn,
        JULIANDAY(dt)                          AS jd
    FROM country_jan
),  
grp_dates AS (                  -- 6.  Group consecutive days: same (jd - rn) fall in one group
    SELECT 
        dt,
        jd - rn AS grp_key
    FROM ordered_dates
),  
seqs AS (                        -- 7.  Build each consecutive-day sequence
    SELECT 
        grp_key,
        MIN(dt)            AS start_date,
        MAX(dt)            AS end_date,
        COUNT(*)           AS num_days
    FROM grp_dates
    GROUP BY grp_key
),  
longest_seq AS (                -- 8.  Keep the longest consecutive sequence in January
    SELECT *
    FROM seqs
    ORDER BY num_days DESC, start_date
    LIMIT 1
),  
period_rows AS (                -- 9.  Rows that fall inside the longest consecutive period
    SELECT cj.*
    FROM country_jan  cj
    JOIN longest_seq ls
      ON cj.dt BETWEEN ls.start_date AND ls.end_date
),  
final_calc AS (                 -- 10.  Calculate required figures
    SELECT
        cc.country_name,
        tc.country_code_2                           AS country_code,
        ls.start_date,
        ls.end_date,
        ls.num_days                                 AS consecutive_days,
        SUM(CASE WHEN pr.capital = 1 THEN 1 ELSE 0 END) AS capital_rows,
        COUNT(*)                                    AS total_rows
    FROM period_rows pr
    JOIN target_country tc   ON pr.country_code_2 = tc.country_code_2
    JOIN longest_seq   ls
    JOIN cities_countries cc ON LOWER(cc.country_code_2) = LOWER(tc.country_code_2)
    GROUP BY cc.country_name, tc.country_code_2, ls.start_date, ls.end_date, ls.num_days
)               -- 11.  Return results with the required proportion
SELECT
    country_name,
    country_code,
    start_date,
    end_date,
    consecutive_days,
    ROUND(1.0 * capital_rows / total_rows, 4) AS proportion_capital_from_longest_period
FROM final_calc;