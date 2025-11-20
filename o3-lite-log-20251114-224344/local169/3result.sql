WITH RECURSIVE year_offsets(n) AS (
        SELECT 1
        UNION ALL
        SELECT n + 1
        FROM year_offsets
        WHERE n < 20
),
/* 1. First recorded term-start for each legislator */
first_terms AS (
    SELECT
        id_bioguide,
        MIN(date(term_start)) AS first_start
    FROM legislators_terms
    GROUP BY id_bioguide
),
/* 2. Cohort whose first term began between 1917-01-01 and 1999-12-31 */
cohort AS (
    SELECT id_bioguide, first_start
    FROM first_terms
    WHERE first_start BETWEEN '1917-01-01' AND '1999-12-31'
),
/* 3. Evaluation (Dec-31) for every legislator and each year offset 1-20 */
evaluations AS (
    SELECT
        c.id_bioguide,
        y.n            AS year_offset,
        /* 31-Dec of (first_start year + offset) */
        date(
            (strftime('%Y', date(c.first_start, '+' || y.n || ' years')) || '-12-31')
        )             AS eval_date
    FROM cohort AS c
    CROSS JOIN year_offsets AS y
),
/* 4. Legislators who are in office on the evaluation date */
in_office AS (
    SELECT DISTINCT
        e.id_bioguide,
        e.year_offset
    FROM evaluations AS e
    JOIN legislators_terms lt
         ON lt.id_bioguide = e.id_bioguide
        AND date(lt.term_start) <= e.eval_date
        AND (lt.term_end IS NULL OR date(lt.term_end) >= e.eval_date)
),
/* 5. Count how many of the cohort are active for each offset */
counts AS (
    SELECT
        y.n                       AS year_offset,
        COUNT(i.id_bioguide)      AS active_count
    FROM year_offsets AS y
    LEFT JOIN in_office i
           ON i.year_offset = y.n
    GROUP BY y.n
)
/* 6. Final retention rate per year offset */
SELECT
    year_offset               AS year_after_start,
    ROUND(
        CAST(active_count AS REAL) /
        (SELECT COUNT(*) FROM cohort),
        4
    )                         AS retention_rate
FROM counts
ORDER BY year_after_start;