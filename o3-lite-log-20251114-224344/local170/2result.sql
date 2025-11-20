WITH min_term AS (          -- 1. earliest term for every legislator
    SELECT id_bioguide,
           MIN(term_start) AS first_start
    FROM legislators_terms
    GROUP BY id_bioguide
),
first_term AS (             -- 2. gender and state associated with that earliest term
    SELECT DISTINCT 
           l.id_bioguide,
           l.gender,
           lt.state,
           mt.first_start
    FROM legislators         l
    JOIN min_term            mt ON l.id_bioguide = mt.id_bioguide
    JOIN legislators_terms   lt 
         ON lt.id_bioguide = mt.id_bioguide 
        AND lt.term_start  = mt.first_start
    WHERE l.gender IN ('M','F')       -- keep only male / female cohorts
),
offsets AS (                -- 3. six required anniversary offsets (years)
    SELECT 0 AS offset UNION ALL
    SELECT 2 UNION ALL
    SELECT 4 UNION ALL
    SELECT 6 UNION ALL
    SELECT 8 UNION ALL
    SELECT 10
),
cohort_dates AS (           -- 4. for every legislator × offset build the “check date”
    SELECT
        f.id_bioguide,
        f.gender,
        f.state,
        o.offset,
        DATE( 
              STRFTIME('%Y', DATE(f.first_start, '+' || o.offset || ' years')) || '-12-31'
        ) AS check_date
    FROM first_term f
    CROSS JOIN offsets o
),
retention AS (              -- 5. determine if each legislator is still serving on that date
    SELECT
        c.state,
        c.gender,
        c.offset,
        COUNT(DISTINCT c.id_bioguide)                                    AS cohort_size,
        COUNT(DISTINCT CASE
                           WHEN lt.term_start <= c.check_date
                            AND lt.term_end   >= c.check_date
                           THEN c.id_bioguide END)                       AS retained
    FROM cohort_dates        c
    LEFT JOIN legislators_terms lt
           ON lt.id_bioguide = c.id_bioguide
          AND lt.term_start <= c.check_date
          AND lt.term_end   >= c.check_date
    GROUP BY c.state, c.gender, c.offset
),
good_state_gender AS (      -- 6. keep (state, gender) pairs whose retention > 0 for ALL 6 offsets
    SELECT  state,
            gender
    FROM    retention
    GROUP BY state, gender
    HAVING  SUM(CASE WHEN retained > 0 THEN 0 ELSE 1 END) = 0   -- no zero-retention points
)
-- 7. states where BOTH male and female cohorts satisfy the rule
SELECT DISTINCT g1.state
FROM   good_state_gender g1
JOIN   good_state_gender g2
       ON g1.state = g2.state
      AND g1.gender = 'M'
      AND g2.gender = 'F'
ORDER BY g1.state;