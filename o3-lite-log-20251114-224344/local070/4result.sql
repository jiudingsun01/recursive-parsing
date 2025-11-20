WITH filtered AS (          -- 1. Chinese cities during July 2021
    SELECT 
        city_id,
        city_name,
        DATE(insert_date) AS dt
    FROM cities
    WHERE country_code_2 = 'cn'
      AND insert_date BETWEEN '2021-07-01' AND '2021-07-31'
),
dates_only AS (             -- 2. distinct dates that have at least one record
    SELECT DISTINCT dt
    FROM filtered
),
seq AS (                     -- 3. build consecutive-date groups
    SELECT 
        dt,
        ROW_NUMBER() OVER (ORDER BY dt) AS rn,
        JULIANDAY(dt) - ROW_NUMBER() OVER (ORDER BY dt) AS grp_key
    FROM dates_only
),
group_stats AS (             -- 4. size of each consecutive-date streak
    SELECT 
        grp_key,
        COUNT(*)                AS streak_len,
        MIN(dt)                 AS start_date
    FROM seq
    GROUP BY grp_key
),
shortest AS (                -- 5a. shortest streak  (earliest if tie)
    SELECT grp_key
    FROM group_stats
    ORDER BY streak_len ASC, start_date ASC
    LIMIT 1
),
longest AS (                 -- 5b. longest streak  (earliest if tie)
    SELECT grp_key
    FROM group_stats
    ORDER BY streak_len DESC, start_date ASC
    LIMIT 1
),
wanted_dates AS (            -- 6. all dates belonging to the chosen streaks
    SELECT s.dt
    FROM seq s
    WHERE s.grp_key IN (SELECT grp_key FROM shortest
                        UNION ALL
                        SELECT grp_key FROM longest)
),
one_city_per_date AS (       -- 7. pick exactly one city per date
    SELECT 
        f.dt,
        MIN(f.city_name) AS city_name          -- choose one city deterministically
    FROM filtered f
    JOIN wanted_dates w ON w.dt = f.dt
    GROUP BY f.dt
)
SELECT 
    dt              AS date,
    UPPER(SUBSTR(city_name,1,1)) || LOWER(SUBSTR(city_name,2)) AS city
FROM one_city_per_date
ORDER BY dt;