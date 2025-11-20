WITH jan_2022 AS (      -- 1. keep only January-2022 rows
    SELECT 
        city_id,
        city_name,
        capital,
        country_code_2,
        DATE(insert_date)          AS ins_date
    FROM cities
    WHERE insert_date BETWEEN '2022-01-01' AND '2022-01-31'
),                                                          -- 2. country that has data on 9 different days
country_with_nine_days AS (
    SELECT country_code_2
    FROM jan_2022
    GROUP BY country_code_2
    HAVING COUNT(DISTINCT ins_date) = 9
),                                                          -- 3. restrict to that country
country_rows AS (
    SELECT *
    FROM jan_2022
    WHERE country_code_2 = (SELECT country_code_2 FROM country_with_nine_days LIMIT 1)
),                                                          -- 4. build list of distinct dates for the country
country_dates AS (
    SELECT DISTINCT ins_date
    FROM country_rows
),                                                          -- 5. create groups of consecutive dates
date_sequences AS (
    SELECT 
        ins_date,
        ROW_NUMBER() OVER (ORDER BY ins_date)                                    AS rn,
        julianday(ins_date) - ROW_NUMBER() OVER (ORDER BY ins_date)              AS grp
    FROM country_dates
),                                                          -- 6. length of each consecutive block
streaks AS (
    SELECT 
        grp,
        MIN(ins_date)                             AS start_date,
        MAX(ins_date)                             AS end_date,
        COUNT(*)                                  AS day_count
    FROM date_sequences
    GROUP BY grp
),                                                          -- 7. longest consecutive streak
longest_streak AS (
    SELECT *
    FROM streaks
    ORDER BY day_count DESC, start_date
    LIMIT 1
),                                                          -- 8. rows that fall inside longest streak period
rows_in_longest_streak AS (
    SELECT cr.*
    FROM country_rows cr
    JOIN longest_streak ls
      ON cr.ins_date BETWEEN ls.start_date AND ls.end_date
)                                                           -- 9. final answer
SELECT 
    cc.country_name                       AS country,
    ls.start_date,
    ls.end_date,
    ls.day_count                          AS consecutive_days,
    ROUND( 
        SUM(CASE WHEN ril.capital = 1 THEN 1 ELSE 0 END) * 1.0 
        / COUNT(*), 
        4
    )                                     AS capital_city_proportion
FROM longest_streak   ls
JOIN rows_in_longest_streak ril   ON 1=1
JOIN cities_countries cc          ON cc.country_code_2 = ril.country_code_2
GROUP BY country, ls.start_date, ls.end_date, ls.day_count;