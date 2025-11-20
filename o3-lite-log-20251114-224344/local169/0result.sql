WITH RECURSIVE
    -- Generate integers 1 … 20 (representing the first 20 year-ends)
    numbers(n) AS (
        SELECT 1
        UNION ALL
        SELECT n + 1 FROM numbers WHERE n < 20
    ),

    -- Earliest (first) term start for every legislator
    first_terms AS (
        SELECT
            id_bioguide,
            MIN(term_start) AS first_start
        FROM legislators_terms
        GROUP BY id_bioguide
    ),

    -- Cohort: legislators whose first term began between 1917-01-01 and 1999-12-31
    cohort AS (
        SELECT *
        FROM first_terms
        WHERE first_start BETWEEN '1917-01-01' AND '1999-12-31'
    ),

    -- Size of the cohort for denominator
    cohort_size AS (
        SELECT COUNT(*) AS cnt FROM cohort
    ),

    -- For every cohort member create 20 reference dates (31-Dec of each year after start)
    ref_dates AS (
        SELECT
            c.id_bioguide,
            n AS year_number,
            printf(
                '%04d-12-31',
                CAST(strftime('%Y', c.first_start) AS INTEGER) + (n - 1)
            ) AS ref_date
        FROM cohort AS c
        CROSS JOIN numbers
    ),

    -- Determine if the legislator was in office on that reference date
    status AS (
        SELECT
            r.year_number,
            r.id_bioguide,
            CASE
                WHEN COUNT(lt.id_bioguide) > 0 THEN 1
                ELSE 0
            END AS retained
        FROM ref_dates AS r
        LEFT JOIN legislators_terms AS lt
               ON lt.id_bioguide = r.id_bioguide
              AND lt.term_start <= r.ref_date
              AND COALESCE(lt.term_end, '9999-12-31') >= r.ref_date
        GROUP BY r.year_number, r.id_bioguide
    )

-- Compute retention rate per year number (1 … 20)
SELECT
    year_number,
    ROUND(SUM(retained) * 1.0 / (SELECT cnt FROM cohort_size), 4) AS retention_rate
FROM status
GROUP BY year_number
ORDER BY year_number;