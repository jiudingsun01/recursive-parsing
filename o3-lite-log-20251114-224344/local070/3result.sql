WITH filtered AS (
    /* 1. Chinese cities with insert dates in July 2021  */
    SELECT
        city_id,
        city_name,
        DATE(insert_date)                           AS insert_date,
        julianday(insert_date)                      AS jd,
        ROW_NUMBER() OVER (ORDER BY DATE(insert_date)) AS rn
    FROM cities
    WHERE country_code_2 = 'cn'
      AND insert_date >= '2021-07-01'
      AND insert_date <  '2021-08-01'
),
grp_calc AS (
    /* 2. Identify consecutive-date streaks (jd-rn constant within a streak) */
    SELECT
        city_id,
        city_name,
        insert_date,
        jd - rn AS grp_id
    FROM filtered
),
grp_sizes AS (
    /* 3. Size of each streak */
    SELECT
        grp_id,
        COUNT(*)          AS streak_len,
        MIN(insert_date)  AS first_date
    FROM grp_calc
    GROUP BY grp_id
),
extremes AS (
    /* 4. Shortest & longest streak lengths */
    SELECT
        MIN(streak_len) AS min_len,
        MAX(streak_len) AS max_len
    FROM grp_sizes
),
min_grp AS (
    /* 5a. One (earliest) shortest streak */
    SELECT grp_id
    FROM grp_sizes
    WHERE streak_len = (SELECT min_len FROM extremes)
    ORDER BY first_date
    LIMIT 1
),
max_grp AS (
    /* 5b. One (earliest) longest streak */
    SELECT grp_id
    FROM grp_sizes
    WHERE streak_len = (SELECT max_len FROM extremes)
    ORDER BY first_date
    LIMIT 1
),
chosen_grps AS (
    /* 6. Combine selected streak IDs */
    SELECT grp_id FROM min_grp
    UNION
    SELECT grp_id FROM max_grp
),
result AS (
    /* 7. One record per date for those streaks */
    SELECT
        insert_date                                   AS date,
        UPPER(SUBSTR(MIN(city_name),1,1)) ||
        LOWER(SUBSTR(MIN(city_name),2))               AS city_name
    FROM grp_calc
    WHERE grp_id IN (SELECT grp_id FROM chosen_grps)
    GROUP BY insert_date
)
SELECT date, city_name
FROM result
ORDER BY date;