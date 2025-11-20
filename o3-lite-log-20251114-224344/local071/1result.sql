WITH filtered AS (
    /* 1.  Keep only June 2022 records and one row per country-date */
    SELECT 
        country_code_2,
        DATE(insert_date) AS dt
    FROM cities
    WHERE insert_date BETWEEN '2022-06-01' AND '2022-06-30'
    GROUP BY country_code_2, dt
),
ordered AS (
    /* 2.  Order each country’s dates and give them row numbers */
    SELECT
        country_code_2,
        dt,
        ROW_NUMBER() OVER (PARTITION BY country_code_2 ORDER BY dt)          AS rn,
        JULIANDAY(dt)                                                        AS jd
    FROM filtered
),
grouped AS (
    /* 3.  Consecutive dates share the same (jd - rn) key */
    SELECT
        country_code_2,
        (jd - rn)                                                            AS grp_key
    FROM ordered
),
streaks AS (
    /* 4.  Length of each consecutive-date streak for every country */
    SELECT
        country_code_2,
        grp_key,
        COUNT(*)                                                             AS streak_len
    FROM grouped
    GROUP BY country_code_2, grp_key
),
max_streaks AS (
    /* 5.  Longest streak per country */
    SELECT
        country_code_2,
        MAX(streak_len)                                                      AS max_streak
    FROM streaks
    GROUP BY country_code_2
),
overall_max AS (
    /* 6.  The longest streak length among all countries */
    SELECT MAX(max_streak) AS longest_streak FROM max_streaks
)
SELECT m.country_code_2
FROM   max_streaks AS m
JOIN   overall_max AS o
ON     m.max_streak = o.longest_streak;