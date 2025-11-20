WITH cn_cities AS (
    SELECT 
        city_id,
        city_name,
        date("insert_date") AS dt                -- keep only the date part
    FROM cities
    WHERE country_code_2 = 'cn'
      AND "insert_date" BETWEEN '2021-07-01' AND '2021-07-31'
),
distinct_dates AS (                               -- one row per date
    SELECT DISTINCT dt
    FROM cn_cities
),
ranked AS (                                       -- add a running number
    SELECT 
        dt,
        ROW_NUMBER() OVER (ORDER BY dt) AS rn
    FROM distinct_dates
),
streaks AS (                                      -- consecutive-date group identifier
    SELECT 
        dt,
        rn,
        julianday(dt) - rn AS grp_id
    FROM ranked
),
streak_lengths AS (                               -- length of every streak
    SELECT 
        grp_id,
        COUNT(*) AS len
    FROM streaks
    GROUP BY grp_id
),
limits AS (                                       -- shortest & longest lengths
    SELECT 
        MIN(len) AS min_len,
        MAX(len) AS max_len
    FROM streak_lengths
),
target_streaks AS (                               -- keep only shortest & longest streaks
    SELECT s.dt
    FROM streaks            AS s
    JOIN streak_lengths      sl ON s.grp_id = sl.grp_id
    JOIN limits              l  ON sl.len IN (l.min_len, l.max_len)
),
one_city_per_date AS (                             -- pick exactly one city for each date
    SELECT 
        ts.dt,
        ( SELECT c.city_name
          FROM cn_cities AS c
          WHERE c.dt = ts.dt
          ORDER BY c.city_id                       -- any deterministic choice
          LIMIT 1
        ) AS city_name
    FROM target_streaks AS ts
)
SELECT 
    dt   AS date,
    UPPER(SUBSTR(city_name,1,1)) || LOWER(SUBSTR(city_name,2)) AS city_name
FROM one_city_per_date
ORDER BY dt;