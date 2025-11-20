WITH june_cities AS (
    -- keep only one record per country and date for June 2022
    SELECT DISTINCT
        country_code_2,
        DATE(insert_date) AS insert_date
    FROM cities
    WHERE insert_date BETWEEN '2022-06-01' AND '2022-06-30'
),
ordered_dates AS (
    -- give each date a position within its country
    SELECT
        country_code_2,
        insert_date,
        ROW_NUMBER() OVER (
            PARTITION BY country_code_2
            ORDER BY insert_date
        ) AS rn
    FROM june_cities
),
runs AS (
    -- consecutive-day sequences share the same “grp” value
    SELECT
        country_code_2,
        insert_date,
        rn,
        JULIANDAY(insert_date) - rn AS grp
    FROM ordered_dates
),
run_lengths AS (
    -- length of each consecutive-day sequence
    SELECT
        country_code_2,
        grp,
        COUNT(*) AS streak_len
    FROM runs
    GROUP BY country_code_2, grp
),
max_per_country AS (
    -- longest streak for each country
    SELECT
        country_code_2,
        MAX(streak_len) AS max_streak
    FROM run_lengths
    GROUP BY country_code_2
),
overall_max AS (
    -- longest streak observed in June 2022
    SELECT MAX(max_streak) AS longest_streak
    FROM max_per_country
)
-- countries that achieved the overall longest streak
SELECT m.country_code_2
FROM max_per_country AS m
JOIN overall_max AS o
  ON m.max_streak = o.longest_streak
ORDER BY m.country_code_2;