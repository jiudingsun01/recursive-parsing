WITH first_terms AS (
    /* first term start date and initial state for every legislator */
    SELECT
        lt.id_bioguide,
        MIN(DATE(lt.term_start)) AS first_start,
        (SELECT lt2.state
         FROM legislators_terms lt2
         WHERE lt2.id_bioguide = lt.id_bioguide
         ORDER BY DATE(lt2.term_start)
         LIMIT 1)                                                    AS first_state
    FROM legislators_terms lt
    GROUP BY lt.id_bioguide
),
gender_state AS (
    /* keep only Male / Female legislators and carry their gender & initial state */
    SELECT
        ft.id_bioguide,
        ft.first_start,
        ft.first_state           AS state,
        l.gender
    FROM first_terms ft
    JOIN legislators l
          ON l.id_bioguide = ft.id_bioguide
    WHERE l.gender IN ('M','F')          -- use standard single-letter gender codes
),
offsets AS (
    /* the six required evaluation points (years after first start) */
    SELECT 0  AS offset_year UNION ALL
    SELECT 2  UNION ALL
    SELECT 4  UNION ALL
    SELECT 6  UNION ALL
    SELECT 8  UNION ALL
    SELECT 10
),
cohorts AS (
    /* one record per legislator-offset combination with the date to test */
    SELECT
        gs.id_bioguide,
        gs.state,
        gs.gender,
        o.offset_year,
        DATE( strftime('%Y', gs.first_start) || '-12-31',
              '+' || o.offset_year || ' years')      AS check_date
    FROM gender_state gs
    CROSS JOIN offsets o
),
service AS (
    /* determine whether each legislator is still serving on each check date */
    SELECT
        c.id_bioguide,
        c.state,
        c.gender,
        c.offset_year,
        SUM( CASE
                 WHEN lt.id_bioguide IS NOT NULL THEN 1
                 ELSE 0
             END )                                   AS in_service
    FROM cohorts c
    LEFT JOIN legislators_terms lt
           ON lt.id_bioguide = c.id_bioguide
          AND DATE(lt.term_start) <= c.check_date
          AND DATE( IFNULL(lt.term_end, '9999-12-31') ) >= c.check_date
    GROUP BY c.id_bioguide, c.state, c.gender, c.offset_year
),
retained AS (
    /* how many legislators from each state / gender remain at each offset */
    SELECT
        state,
        gender,
        offset_year,
        COUNT( CASE WHEN in_service > 0 THEN 1 END ) AS retained_cnt
    FROM service
    GROUP BY state, gender, offset_year
),
state_gender_ok AS (
    /* a state/gender pair is OK if retention is non-zero at ALL six offsets */
    SELECT
        state,
        gender
    FROM retained
    GROUP BY state, gender
    HAVING MIN(retained_cnt) > 0
),
state_ok AS (
    /* keep only states that are OK for BOTH male and female legislators */
    SELECT state
    FROM state_gender_ok
    GROUP BY state
    HAVING COUNT(DISTINCT gender) = 2
)
SELECT DISTINCT state
FROM state_ok
ORDER BY state;