WITH jan_dates AS (      -- every day that saw an insertion in Jan-2022
    SELECT
        country_code_2,
        DATE(insert_date) AS d
    FROM cities
    WHERE strftime('%Y-%m',insert_date) = '2022-01'
    GROUP BY country_code_2 , DATE(insert_date)
),
country_counts AS (      -- country that has data on exactly 9 different days
    SELECT country_code_2 ,
           COUNT(*) AS num_days
    FROM jan_dates
    GROUP BY country_code_2
    HAVING num_days = 9
    LIMIT 1
),
country_dates AS (       -- all of the 9 days for that country
    SELECT d
    FROM jan_dates
    WHERE country_code_2 = (SELECT country_code_2 FROM country_counts)
),
ordered_dates AS (       -- put the days in order and look at the previous day
    SELECT d ,
           LAG(d) OVER (ORDER BY d) AS prev_d
    FROM country_dates
),
flagged AS (             -- mark the start of every new consecutive-days block
    SELECT d ,
           CASE
               WHEN prev_d IS NULL 
                 OR julianday(d) - julianday(prev_d) <> 1 THEN 1 
               ELSE 0 
           END AS new_group
    FROM ordered_dates
),
grp_assign AS (          -- assign a group number to each consecutive block
    SELECT d ,
           SUM(new_group) OVER (ORDER BY d) AS grp
    FROM flagged
),
grp_stats AS (           -- length & limits of every consecutive block
    SELECT grp,
           MIN(d) AS start_date,
           MAX(d) AS end_date,
           COUNT(*) AS length
    FROM grp_assign
    GROUP BY grp
),
longest AS (             -- keep the longest consecutive block
    SELECT *
    FROM grp_stats
    ORDER BY length DESC , start_date
    LIMIT 1
),
period_data AS (         -- all rows inserted during that longest period
    SELECT *
    FROM cities
    WHERE country_code_2 = (SELECT country_code_2 FROM country_counts)
      AND DATE(insert_date) BETWEEN (SELECT start_date FROM longest)
                               AND (SELECT end_date   FROM longest)
      AND strftime('%Y-%m',insert_date) = '2022-01'
)
SELECT
    (SELECT country_name
       FROM cities_countries
      WHERE country_code_2 = (SELECT country_code_2 FROM country_counts)
      LIMIT 1)                            AS country_name,
    (SELECT start_date FROM longest)      AS consecutive_period_start,
    (SELECT end_date   FROM longest)      AS consecutive_period_end,
    (SELECT length      FROM longest)     AS consecutive_days,
    ROUND( SUM(CASE WHEN capital = 1 THEN 1 ELSE 0 END) * 1.0 / COUNT(*) , 4)
                                          AS capital_city_proportion
FROM period_data;