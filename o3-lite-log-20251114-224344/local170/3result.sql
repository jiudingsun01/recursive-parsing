WITH first_terms AS (
    /* first term start date for every legislator */
    SELECT 
        id_bioguide,
        MIN(term_start)            AS first_start
    FROM legislators_terms
    GROUP BY id_bioguide
),
first_terms_state AS (
    /* attach the state that the legislator represented in that very first term */
    SELECT 
        ft.id_bioguide,
        ft.first_start,
        lt.state
    FROM first_terms ft
    JOIN legislators_terms lt
          ON lt.id_bioguide = ft.id_bioguide
         AND lt.term_start  = ft.first_start
),
initial_cohort AS (
    /* keep only male / female legislators and bring in gender */
    SELECT 
        fts.id_bioguide,
        fts.state,
        l.gender,
        fts.first_start
    FROM first_terms_state fts
    JOIN legislators l
          ON l.id_bioguide = fts.id_bioguide
    WHERE l.gender IN ('M', 'F')                -- restrict to the two cohorts
),
intervals AS (
    SELECT 0  AS n UNION ALL
    SELECT 2  UNION ALL
    SELECT 4  UNION ALL
    SELECT 6  UNION ALL
    SELECT 8  UNION ALL
    SELECT 10
),
cohort_dates AS (
    /* for every legislator build the 6 evaluation dates */
    SELECT
        ic.id_bioguide,
        ic.state,
        ic.gender,
        i.n                         AS interval_years,
        printf('%04d-12-31',
               CAST(substr(ic.first_start,1,4) AS INTEGER) + i.n) AS target_date
    FROM initial_cohort ic
    CROSS JOIN intervals i
),
retained AS (
    /* was the legislator still serving on that target date? */
    SELECT
        cd.state,
        cd.gender,
        cd.interval_years,
        COUNT(DISTINCT cd.id_bioguide) AS retained_cnt
    FROM cohort_dates cd
    JOIN legislators_terms lt
          ON lt.id_bioguide = cd.id_bioguide
         AND lt.term_start <= cd.target_date
         AND lt.term_end   >= cd.target_date          -- serving on that day
    GROUP BY cd.state, cd.gender, cd.interval_years
),
state_gender_ok AS (
    /* keep state-gender pairs that have at least one retained legislator
       at ALL six time points (0,2,4,6,8,10) */
    SELECT
        state,
        gender
    FROM retained
    GROUP BY state, gender
    HAVING COUNT(*) = 6          -- we have a row (thus cnt>0) for every interval
),
state_ok AS (
    /* keep states where BOTH genders satisfied the above requirement */
    SELECT state
    FROM state_gender_ok
    GROUP BY state
    HAVING SUM(CASE WHEN gender = 'M' THEN 1 ELSE 0 END) = 1
       AND SUM(CASE WHEN gender = 'F' THEN 1 ELSE 0 END) = 1
)

SELECT DISTINCT state
FROM state_ok
ORDER BY state;