WITH china_july AS (
    /* 1.  All Chinese city rows in July 2021  */
    SELECT 
        city_id,
        city_name,
        DATE(insert_date) AS d               -- keep only the date part
    FROM cities
    WHERE country_code_2 = 'cn'
      AND insert_date BETWEEN '2021-07-01' AND '2021-07-31'
),
distinct_dates AS (
    /* 2.  One representative city per date (pick the alphabetically-first city) */
    SELECT 
        d,
        MIN(city_name) AS city_name
    FROM china_july
    GROUP BY d
),
ordered_dates AS (
    /* 3.  Order dates and prepare for streak calculation */
    SELECT
        d,
        UPPER(SUBSTR(city_name,1,1)) || LOWER(SUBSTR(city_name,2)) AS city_name,
        JULIANDAY(d) AS jd
    FROM distinct_dates
),
seq AS (
    /* 4.  Find gaps between consecutive dates */
    SELECT
        *,
        JULIANDAY(d) - LAG(JULIANDAY(d)) OVER (ORDER BY d) AS diff
    FROM ordered_dates
),
grp AS (
    /* 5.  Assign a group id to each consecutive-date streak */
    SELECT
        *,
        SUM(CASE WHEN diff IS NULL OR diff > 1 THEN 1 ELSE 0 END) 
            OVER (ORDER BY d) AS grp_id
    FROM seq
),
streak_len AS (
    /* 6.  Compute length of each streak */
    SELECT 
        grp_id,
        COUNT(*)        AS len,
        MIN(d)          AS start_date
    FROM grp
    GROUP BY grp_id
),
limits AS (
    /* 7.  Determine shortest and longest streak lengths */
    SELECT 
        MIN(len) AS min_len,
        MAX(len) AS max_len
    FROM streak_len
),
chosen_grps AS (
    /* 8.  Choose the (one) shortest and (one) longest streaks
           (earliest start_date in case of ties) */
    SELECT grp_id
    FROM streak_len, limits
    WHERE (len = min_len OR len = max_len)
    ORDER BY len, start_date      -- shortest first, then longest
    LIMIT 2                       -- at most two groups (shortest & longest)
),
final AS (
    /* 9.  Collect the dates and city names for the selected streaks */
    SELECT 
        d        AS date,
        city_name
    FROM grp
    WHERE grp_id IN (SELECT grp_id FROM chosen_grps)
)
SELECT 
    date,
    city_name
FROM final
ORDER BY date;