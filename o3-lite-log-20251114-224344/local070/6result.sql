WITH filtered AS (   -- 1)  keep only Chinese cities in July 2021
    SELECT 
        DATE(insert_date)               AS dt,
        city_name,
        city_id
    FROM cities
    WHERE country_code_2 = 'cn'
      AND DATE(insert_date) BETWEEN '2021-07-01' AND '2021-07-31'
),

per_date AS (        -- 2)  choose exactly one city per date (smallest city_id)
    SELECT
        dt,
        city_name,
        ROW_NUMBER() OVER (PARTITION BY dt ORDER BY city_id) AS rn
    FROM filtered
),

single AS (          -- 3)  the single record for each date
    SELECT dt, city_name
    FROM per_date
    WHERE rn = 1
),

ordered AS (         -- 4)  prepare for streak calculation
    SELECT
        dt,
        city_name,
        ROW_NUMBER() OVER (ORDER BY dt)                       AS rn,
        julianday(dt) - ROW_NUMBER() OVER (ORDER BY dt)       AS grp
    FROM single
),

streaks AS (         -- 5)  length of each consecutive-date streak
    SELECT
        grp,
        COUNT(*) AS streak_len
    FROM ordered
    GROUP BY grp
),

max_len AS (SELECT MAX(streak_len) AS len FROM streaks),   -- longest streak length
min_len AS (SELECT MIN(streak_len) AS len FROM streaks),   -- shortest streak length

chosen AS (          -- 6)  collect dates belonging to longest & shortest streaks
    SELECT o.dt, o.city_name, 'longest' AS streak_type
    FROM ordered  o
    JOIN streaks  s  ON o.grp = s.grp
    JOIN max_len  ml ON s.streak_len = ml.len
    
    UNION ALL
    
    SELECT o.dt, o.city_name, 'shortest' AS streak_type
    FROM ordered  o
    JOIN streaks  s  ON o.grp = s.grp
    JOIN min_len  ml ON s.streak_len = ml.len
)

-- 7)  final requested output
SELECT
    dt  AS date,
    UPPER(SUBSTR(city_name,1,1)) || LOWER(SUBSTR(city_name,2)) AS city_name,
    streak_type
FROM chosen
ORDER BY streak_type, date;