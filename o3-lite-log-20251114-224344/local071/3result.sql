WITH june_cities AS (
    -- 1. Keep only one record per country-date for June 2022
    SELECT DISTINCT
        country_code_2,
        DATE(insert_date) AS dt
    FROM cities
    WHERE insert_date BETWEEN '2022-06-01' AND '2022-06-30'
),
ordered_dates AS (
    -- 2. Order dates within each country and give them a row number
    SELECT
        country_code_2,
        dt,
        ROW_NUMBER() OVER (PARTITION BY country_code_2 ORDER BY dt) AS rn,
        julianday(dt) AS jd
    FROM june_cities
),
consec_groups AS (
    -- 3. Consecutive-day trick: (julianday - row_number) is constant within a streak
    SELECT
        country_code_2,
        jd - rn AS grp_id
    FROM ordered_dates
),
streak_lengths AS (
    -- 4. Length of each streak within each country
    SELECT
        country_code_2,
        grp_id,
        COUNT(*) AS streak_len
    FROM consec_groups
    GROUP BY country_code_2, grp_id
),
max_streak_per_country AS (
    -- 5. Longest streak length per country
    SELECT
        country_code_2,
        MAX(streak_len) AS max_streak
    FROM streak_lengths
    GROUP BY country_code_2
),
overall_max AS (
    -- 6. The overall longest streak length among all countries
    SELECT MAX(max_streak) AS longest_streak
    FROM max_streak_per_country
)
-- 7. Return the 2-letter country codes that achieved this longest streak
SELECT
    m.country_code_2
FROM
    max_streak_per_country AS m,
    overall_max              AS o
WHERE
    m.max_streak = o.longest_streak
ORDER BY
    m.country_code_2;