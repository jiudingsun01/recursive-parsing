WITH june_cities AS (
    -- 1.  Cities inserted during June 2022
    SELECT
        country_code_2,
        insert_date,
        julianday(insert_date) AS jd
    FROM cities
    WHERE insert_date BETWEEN '2022-06-01' AND '2022-06-30'
),
ordered AS (
    -- 2.  Order rows per country and give them a running index
    SELECT
        country_code_2,
        insert_date,
        jd,
        ROW_NUMBER() OVER (PARTITION BY country_code_2 ORDER BY insert_date) AS rn
    FROM june_cities
),
grouped AS (
    -- 3.  Consecutive-day sequences share the same (jd - rn) value
    SELECT
        country_code_2,
        (jd - rn) AS grp_key
    FROM ordered
),
streak_lengths AS (
    -- 4.  Length of each consecutive-day sequence per country
    SELECT
        country_code_2,
        grp_key,
        COUNT(*) AS streak_len
    FROM grouped
    GROUP BY country_code_2, grp_key
),
country_max AS (
    -- 5.  Longest streak per country
    SELECT
        country_code_2,
        MAX(streak_len) AS max_streak
    FROM streak_lengths
    GROUP BY country_code_2
),
overall_max AS (
    -- 6.  The global longest streak length
    SELECT MAX(max_streak) AS longest_streak FROM country_max
)
-- 7.  Countries whose longest streak equals the global maximum
SELECT country_code_2
FROM country_max
WHERE max_streak = (SELECT longest_streak FROM overall_max);