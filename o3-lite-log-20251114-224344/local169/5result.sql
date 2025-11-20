WITH
/* 1.  Legislators whose very first term began between 1917-01-01 and 1999-12-31 */
first_terms AS (
    SELECT
        id_bioguide,
        MIN(term_start) AS first_start
    FROM legislators_terms
    GROUP BY id_bioguide
    HAVING first_start BETWEEN '1917-01-01' AND '1999-12-31'
),

/* 2.  20 yearly periods (Year 1 … Year 20) */
periods(year_number) AS (
    SELECT 1
    UNION ALL
    SELECT year_number + 1
    FROM periods
    WHERE year_number < 20
),

/* 3.  Size of the cohort */
cohort_size AS (
    SELECT COUNT(*) AS total FROM first_terms
),

/* 4.  For every period, count how many of the cohort are still in office
        on 31-Dec of the (start_year + period-1) */
retained AS (
    SELECT
        p.year_number,
        COUNT(DISTINCT ft.id_bioguide) AS retained_cnt
    FROM periods            p
    JOIN first_terms        ft
    JOIN legislators_terms  lt
          ON lt.id_bioguide = ft.id_bioguide
    WHERE
        /* Date being checked: 31-Dec of (start_year + period-1) */
        lt.term_start 
            <= printf('%04d-12-31',
                      CAST(strftime('%Y', ft.first_start) AS INTEGER) + p.year_number - 1)
        AND (
            lt.term_end IS NULL
            OR lt.term_end 
                >= printf('%04d-12-31',
                          CAST(strftime('%Y', ft.first_start) AS INTEGER) + p.year_number - 1)
        )
    GROUP BY p.year_number
)

/* 5.  Assemble final result – list every period even if no one retained */
SELECT
    p.year_number,
    COALESCE(r.retained_cnt, 0)                        AS legislators_retained,
    ROUND(
        COALESCE(r.retained_cnt, 0) * 1.0 / cs.total,
        4
    )                                                 AS retention_rate
FROM periods p
LEFT JOIN retained     r  ON r.year_number = p.year_number
CROSS JOIN cohort_size cs
ORDER BY p.year_number;