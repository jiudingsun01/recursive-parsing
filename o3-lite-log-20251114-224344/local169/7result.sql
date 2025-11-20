WITH
-- 1.  Find each legislator’s very first term
earliest_terms AS (
    SELECT 
        id_bioguide,
        MIN(DATE(term_start)) AS first_term_start
    FROM legislators_terms
    GROUP BY id_bioguide
),

-- 2.  Keep only those whose first term began between 1917-01-01 and 1999-12-31
cohort AS (
    SELECT id_bioguide, first_term_start
    FROM earliest_terms
    WHERE first_term_start BETWEEN '1917-01-01' AND '1999-12-31'
),

-- 3.  Generate the integers 1 … 20 (years after start)
series(year_offset) AS (
    SELECT 1
    UNION ALL
    SELECT year_offset + 1 FROM series WHERE year_offset < 20
),

-- 4.  For every cohort member and every year-offset, build the 31-Dec check date
check_dates AS (
    SELECT
        c.id_bioguide,
        s.year_offset,
        (strftime('%Y', DATE(c.first_term_start, '+' || s.year_offset || ' years')) || '-12-31') AS check_date
    FROM cohort c
    CROSS JOIN series s
),

-- 5.  Flag whether the legislator was in office on that 31-Dec
retention_flags AS (
    SELECT
        cd.id_bioguide,
        cd.year_offset,
        MAX(
            CASE
                WHEN DATE(cd.check_date) 
                     BETWEEN DATE(lt.term_start) AND DATE(lt.term_end)
                THEN 1 ELSE 0
            END
        ) AS retained
    FROM check_dates cd
    LEFT JOIN legislators_terms lt
        ON lt.id_bioguide = cd.id_bioguide
    GROUP BY cd.id_bioguide, cd.year_offset
),

-- 6.  Cohort size (constant denominator)
cohort_size AS (
    SELECT COUNT(*) AS total FROM cohort
)

-- 7.  Calculate annual retention rate for the first 20 years
SELECT
    year_offset AS years_after_start,
    printf('%.4f', 
           CAST(SUM(retained) AS REAL) / (SELECT total FROM cohort_size)
    ) AS retention_rate
FROM retention_flags
GROUP BY year_offset
ORDER BY year_offset;