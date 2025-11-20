WITH filtered AS (
    -- 1. Keep only city records inserted in June 2022 and take one row per day-country
    SELECT DISTINCT
        country_code_2,
        DATE(insert_date) AS insert_date
    FROM cities
    WHERE insert_date BETWEEN '2022-06-01' AND '2022-06-30'
),
ordered AS (
    -- 2. Order the dates per country and give each a running number
    SELECT
        country_code_2,
        insert_date,
        ROW_NUMBER() OVER (PARTITION BY country_code_2 ORDER BY insert_date) AS rn,
        JULIANDAY(insert_date) AS jd
    FROM filtered
),
groups AS (
    -- 3. Consecutive dates share the same (jd - rn) value; this identifies streak groups
    SELECT
        country_code_2,
        insert_date,
        jd - rn AS grp_key
    FROM ordered
),
streak_lengths AS (
    -- 4. Count length of every consecutive-days streak
    SELECT
        country_code_2,
        grp_key,
        COUNT(*) AS streak_len
    FROM groups
    GROUP BY country_code_2, grp_key
),
country_max AS (
    -- 5. For each country, keep its longest streak length
    SELECT
        country_code_2,
        MAX(streak_len) AS max_streak_len
    FROM streak_lengths
    GROUP BY country_code_2
),
global_max AS (
    -- 6. Find the overall longest streak length among all countries
    SELECT MAX(max_streak_len) AS longest_len
    FROM country_max
)
-- 7. Return the country codes whose longest streak equals the global longest streak
SELECT
    country_code_2
FROM country_max
WHERE max_streak_len = (SELECT longest_len FROM global_max);