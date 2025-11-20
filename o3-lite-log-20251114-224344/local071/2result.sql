WITH june_cities AS (
    -- 1.  Keep only the cities whose insert_date is in June 2022
    SELECT
        country_code_2,
        DATE(insert_date) AS dt
    FROM cities
    WHERE DATE(insert_date) BETWEEN '2022-06-01' AND '2022-06-30'
),
ranked AS (
    -- 2.  Give each country’s rows a running number (row_number)
    SELECT
        country_code_2,
        dt,
        ROW_NUMBER() OVER (PARTITION BY country_code_2 ORDER BY dt) AS rn,
        JULIANDAY(dt) AS jd
    FROM june_cities
),
grouped AS (
    -- 3.  Consecutive dates share the same (julianday – row_number) value
    SELECT
        country_code_2,
        jd - rn AS grp_id
    FROM ranked
),
streaks AS (
    -- 4.  Length of each consecutive-day streak within each country
    SELECT
        country_code_2,
        grp_id,
        COUNT(*) AS streak_len
    FROM grouped
    GROUP BY country_code_2, grp_id
),
country_max AS (
    -- 5.  Longest streak for every country
    SELECT
        country_code_2,
        MAX(streak_len) AS max_streak
    FROM streaks
    GROUP BY country_code_2
),
global_max AS (
    -- 6.  The longest streak observed among all countries
    SELECT MAX(max_streak) AS longest_streak FROM country_max
)
-- 7.  Return the country codes whose longest streak equals the global maximum
SELECT
    country_code_2
FROM country_max
JOIN global_max
  ON country_max.max_streak = global_max.longest_streak;