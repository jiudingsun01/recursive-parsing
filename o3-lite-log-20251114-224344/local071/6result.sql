WITH dates AS (
    -- keep only unique insert dates that fall in June 2022
    SELECT DISTINCT 
           country_code_2, 
           DATE(insert_date) AS dt
    FROM cities
    WHERE DATE(insert_date) BETWEEN '2022-06-01' AND '2022-06-30'
),
seq AS (
    -- assign a running number per country to help detect consecutive-day streaks
    SELECT
        country_code_2,
        dt,
        -- difference between the Julian day value and the row number stays
        -- constant within a consecutive sequence
        julianday(dt) - ROW_NUMBER() OVER (
            PARTITION BY country_code_2 
            ORDER BY dt
        ) AS grp
    FROM dates
),
streaks AS (
    -- length of every consecutive-day streak for each country
    SELECT 
        country_code_2,
        grp,
        COUNT(*) AS streak_len
    FROM seq
    GROUP BY country_code_2, grp
),
max_streaks AS (
    -- longest streak length per country
    SELECT
        country_code_2,
        MAX(streak_len) AS max_streak
    FROM streaks
    GROUP BY country_code_2
),
global_max AS (
    -- the overall longest streak length across all countries
    SELECT MAX(max_streak) AS max_streak
    FROM max_streaks
)
-- countries whose longest streak equals the overall longest streak
SELECT m.country_code_2
FROM   max_streaks AS m
JOIN   global_max  AS g
  ON   m.max_streak = g.max_streak;