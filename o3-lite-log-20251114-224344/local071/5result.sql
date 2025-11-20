WITH june_cities AS (
    -- 1. Keep only insertions in June 2022 and one row per country-day
    SELECT DISTINCT
           country_code_2,
           DATE(insert_date) AS insert_dt           -- keep date only (yyyy-mm-dd)
    FROM   cities
    WHERE  insert_date BETWEEN '2022-06-01' AND '2022-06-30'
),
num AS (
    -- 2. Give each country’s dates a sequential number
    SELECT
        country_code_2,
        insert_dt,
        ROW_NUMBER() OVER (PARTITION BY country_code_2 ORDER BY insert_dt) AS rn,
        JULIANDAY(insert_dt) AS jd
    FROM june_cities
),
grp AS (
    -- 3. Consecutive dates have constant (jd - rn); use that to form groups
    SELECT
        country_code_2,
        rn,
        jd,
        jd - rn AS grp_key
    FROM num
),
streaks AS (
    -- 4. Count length of every consecutive-date group (streak)
    SELECT
        country_code_2,
        COUNT(*) AS streak_len
    FROM grp
    GROUP BY country_code_2, grp_key
),
longest_per_country AS (
    -- 5. Longest streak for each country
    SELECT
        country_code_2,
        MAX(streak_len) AS longest_streak
    FROM streaks
    GROUP BY country_code_2
),
max_streak AS (
    -- 6. Global longest streak length across all countries
    SELECT MAX(longest_streak) AS max_len
    FROM   longest_per_country
)
-- 7. Return all countries whose longest streak equals the global maximum
SELECT country_code_2
FROM   longest_per_country
WHERE  longest_streak = (SELECT max_len FROM max_streak);