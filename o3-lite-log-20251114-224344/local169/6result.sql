WITH
/* 1. List of the first 20 year-offsets (no recursion) */
periods(n) AS (
    SELECT 1 UNION ALL SELECT 2 UNION ALL SELECT 3 UNION ALL SELECT 4 UNION ALL SELECT 5 UNION ALL
    SELECT 6 UNION ALL SELECT 7 UNION ALL SELECT 8 UNION ALL SELECT 9 UNION ALL SELECT 10 UNION ALL
    SELECT 11 UNION ALL SELECT 12 UNION ALL SELECT 13 UNION ALL SELECT 14 UNION ALL SELECT 15 UNION ALL
    SELECT 16 UNION ALL SELECT 17 UNION ALL SELECT 18 UNION ALL SELECT 19 UNION ALL SELECT 20
),

/* 2. First term start date for every legislator */
first_terms AS (
    SELECT
        id_bioguide,
        MIN(term_start) AS first_start
    FROM legislators_terms
    GROUP BY id_bioguide
),

/* 3. Cohort: first terms starting 1917-01-01 through 1999-12-31 */
cohort AS (
    SELECT id_bioguide, first_start
    FROM first_terms
    WHERE first_start BETWEEN '1917-01-01' AND '1999-12-31'
),

/* 4. Size of the cohort (for later rate calculation) */
cohort_size AS (
    SELECT COUNT(*) AS total FROM cohort
),

/* 5. Build a December-31 “checkpoint” date for every legislator & offset */
checkpoints AS (
    SELECT
        c.id_bioguide,
        p.n                            AS years_after_start,
        DATE(
            printf('%04d-12-31',
                   CAST(strftime('%Y', c.first_start) AS INTEGER) + (p.n - 1)
            )
        )                              AS check_date
    FROM cohort c
    CROSS JOIN periods p
),

/* 6. Keep (legislator, year_offset) pairs where the legislator is in office on that date */
in_office AS (
    SELECT DISTINCT
        cp.id_bioguide,
        cp.years_after_start
    FROM checkpoints cp
    JOIN legislators_terms lt
      ON lt.id_bioguide = cp.id_bioguide
     AND lt.term_start <= cp.check_date
     AND lt.term_end   >= cp.check_date
)

/* 7. Compute retention rate for each of the 20 years */
SELECT
    p.n AS years_after_start,
    ROUND(
        COALESCE(
            CAST(COUNT(io.id_bioguide) AS REAL) / (SELECT total FROM cohort_size),
            0
        ),
        4
    ) AS retention_rate
FROM periods p
LEFT JOIN in_office io
       ON io.years_after_start = p.n
GROUP BY p.n
ORDER BY p.n;