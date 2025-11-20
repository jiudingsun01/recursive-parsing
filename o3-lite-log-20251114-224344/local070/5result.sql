WITH cn_july AS (              -- 1.  All Chinese city records in July 2021
    SELECT DISTINCT DATE(insert_date) AS d
    FROM cities
    WHERE country_code_2 = 'cn'
      AND insert_date BETWEEN '2021-07-01' AND '2021-07-31'
),
dated AS (                     -- 2.  Give each date a row number
    SELECT d,
           ROW_NUMBER() OVER (ORDER BY d) AS rn,
           CAST(julianday(d) AS INTEGER)         AS jd
    FROM cn_july
),
grouped AS (                   -- 3.  Consecutive-day grouping key
    SELECT d,
           rn - jd AS grp
    FROM dated
),
streak_sizes AS (              -- 4.  Length of each streak
    SELECT grp, COUNT(*) AS len
    FROM grouped
    GROUP BY grp
),
extremes AS (                  -- 5.  Locate shortest & longest streak lengths
    SELECT MIN(len) AS min_len,
           MAX(len) AS max_len
    FROM streak_sizes
),
wanted_grps AS (               -- 6.  Groups belonging to those extremes
    SELECT DISTINCT grp
    FROM streak_sizes
    JOIN extremes
      ON len = min_len OR len = max_len
),
wanted_dates AS (              -- 7.  Dates that are part of the wanted streaks
    SELECT d
    FROM grouped
    WHERE grp IN (SELECT grp FROM wanted_grps)
),
one_city_per_date AS (         -- 8.  Pick exactly one city (lowest id) per date
    SELECT DATE(c.insert_date) AS d,
           MIN(c.city_id)      AS city_id
    FROM cities c
    JOIN wanted_dates w ON DATE(c.insert_date) = w.d
    WHERE c.country_code_2 = 'cn'
    GROUP BY d
)
SELECT
    o.d                                  AS date,
    UPPER(SUBSTR(c.city_name,1,1)) ||
    LOWER(SUBSTR(c.city_name,2))         AS city_name
FROM one_city_per_date  o
JOIN cities               c  ON c.city_id = o.city_id
ORDER BY o.d;