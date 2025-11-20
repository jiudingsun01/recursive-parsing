WITH dates AS (
    -- 1.  Keep exactly one city per day (the one with the
    --    smallest city_id) for China in July 2021
    SELECT
        insert_date,
        MIN(city_name) AS city_name          -- any single city per day
    FROM cities
    WHERE country_code_2 = 'cn'
      AND insert_date BETWEEN '2021-07-01' AND '2021-07-31'
    GROUP BY insert_date
),
streaks AS (
    -- 2.  Tag each date with a “group id” so consecutive
    --     dates share the same grp
    SELECT
        insert_date,
        city_name,
        julianday(insert_date)
          - ROW_NUMBER() OVER (ORDER BY insert_date) AS grp
    FROM dates
),
len_per_grp AS (
    -- 3.  Calculate length of each consecutive-date streak
    SELECT
        grp,
        COUNT(*) AS streak_len
    FROM streaks
    GROUP BY grp
),
wanted_grps AS (
    -- 4.  Identify the shortest and longest streak(s)
    SELECT grp
    FROM len_per_grp
    WHERE streak_len = (SELECT MAX(streak_len) FROM len_per_grp)
    UNION ALL
    SELECT grp
    FROM len_per_grp
    WHERE streak_len = (SELECT MIN(streak_len) FROM len_per_grp)
)
-- 5.  Return one record per date for both the shortest and longest streaks
SELECT
    s.insert_date,
    UPPER(SUBSTR(s.city_name,1,1)) || LOWER(SUBSTR(s.city_name,2)) AS city_name
FROM streaks AS s
JOIN wanted_grps AS w
  ON s.grp = w.grp
ORDER BY s.insert_date;