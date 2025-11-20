WITH china_july AS (
    -- 1. All distinct insert dates for Chinese cities during July 2021
    SELECT DISTINCT insert_date
    FROM cities
    WHERE country_code_2 = 'cn'
      AND insert_date BETWEEN '2021-07-01' AND '2021-07-31'
),
ordered_dates AS (
    -- 2. Order the dates and assign row numbers
    SELECT 
        insert_date AS dt,
        ROW_NUMBER() OVER (ORDER BY insert_date) AS rn
    FROM china_july
),
streaks AS (
    -- 3. Identify streaks of consecutive dates
    SELECT 
        dt,
        rn,
        julianday(dt) - rn AS grp          -- constant value within each streak
    FROM ordered_dates
),
streak_info AS (
    -- 4. Compute length of each streak
    SELECT 
        grp,
        COUNT(*) AS streak_len
    FROM streaks
    GROUP BY grp
),
shortest AS (
    -- 5a. One (any) shortest streak
    SELECT grp
    FROM streak_info
    WHERE streak_len = (SELECT MIN(streak_len) FROM streak_info)
    LIMIT 1
),
longest AS (
    -- 5b. One (any) longest streak
    SELECT grp
    FROM streak_info
    WHERE streak_len = (SELECT MAX(streak_len) FROM streak_info)
    LIMIT 1
),
selected_streaks AS (
    -- 6. Combine the two chosen streak identifiers
    SELECT grp FROM shortest
    UNION ALL
    SELECT grp FROM longest
),
dates_in_streaks AS (
    -- 7. All dates belonging to the chosen streaks
    SELECT s.dt
    FROM streaks s
    JOIN selected_streaks ss
      ON s.grp = ss.grp
)
-- 8. For every date in the selected streaks, return one city name (capitalised)
SELECT 
    d.dt AS date,
    UPPER(SUBSTR(MIN(c.city_name), 1, 1)) || LOWER(SUBSTR(MIN(c.city_name), 2)) AS city_name
FROM dates_in_streaks d
JOIN cities c
  ON c.insert_date = d.dt
 AND c.country_code_2 = 'cn'
GROUP BY d.dt
ORDER BY d.dt;