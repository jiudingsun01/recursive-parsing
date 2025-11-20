WITH
/* 1.  Legislators whose FIRST term began between 1917-01-01 and 1999-12-31 */
cohort AS (
    SELECT
        id_bioguide,
        DATE(MIN(term_start)) AS start_date
    FROM legislators_terms
    GROUP BY id_bioguide
    HAVING start_date BETWEEN '1917-01-01' AND '1999-12-31'
),

/* 2.  Generate the 20 yearly checkpoints (1 … 20 years after start) */
offsets(offset) AS (
    SELECT 1
    UNION ALL
    SELECT offset + 1 FROM offsets WHERE offset < 20
),

/* 3.  Size of the original cohort (denominator for the rate) */
cohort_size AS (
    SELECT COUNT(*) AS total FROM cohort
),

/* 4.  For each offset determine how many of the cohort are still in office
        on 31-Dec of the (start_year + offset) */
retention AS (
    SELECT
        o.offset,
        COUNT(DISTINCT c.id_bioguide) AS retained
    FROM offsets        AS o
    CROSS JOIN cohort   AS c
    JOIN legislators_terms lt
         ON lt.id_bioguide = c.id_bioguide
    /* 31-Dec of the relevant year for this legislator */
    WHERE DATE(
              (CAST(STRFTIME('%Y', c.start_date) AS INTEGER) + o.offset) || '-12-31'
          )
          BETWEEN lt.term_start AND lt.term_end
    GROUP BY o.offset
),

/* 5.  Combine to compute the annual retention rate (show all 20 years) */
results AS (
    SELECT
        o.offset                    AS year_after_start,
        COALESCE(r.retained, 0)     AS legislators_retained,
        cs.total                    AS cohort_size,
        ROUND( COALESCE(r.retained, 0) * 1.0 / cs.total , 4) AS retention_rate
    FROM offsets o
    CROSS JOIN cohort_size cs
    LEFT JOIN retention r ON r.offset = o.offset
)

SELECT
    year_after_start,
    retention_rate
FROM results
ORDER BY year_after_start;