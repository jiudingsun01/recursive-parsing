WITH 
/* 1. Find each legislator’s very first term start date */
first_term AS (
    SELECT 
        id_bioguide,
        MIN(date(term_start)) AS start_date
    FROM legislators_terms
    GROUP BY id_bioguide
),

/* 2. Keep only the cohort whose FIRST term began 1917-01-01 … 1999-12-31 */
cohort AS (
    SELECT *
    FROM first_term
    WHERE start_date BETWEEN '1917-01-01' AND '1999-12-31'
),

/* 3. How many legislators are in that cohort? */
cohort_size AS (
    SELECT COUNT(*) AS total_cnt FROM cohort
),

/* 4. Numbers 1 … 20 representing the first 20 years after the initial start */
nums(n) AS (
    SELECT 1
    UNION ALL
    SELECT n + 1 FROM nums WHERE n < 20
),

/* 5. For every legislator and every “year-n” date (Dec 31 of start_year+n-1),
      check whether the legislator held ANY term covering that date.            */
retention_raw AS (
    SELECT 
        n,
        c.id_bioguide
    FROM nums
    JOIN cohort            AS c
    JOIN legislators_terms AS lt
          ON lt.id_bioguide = c.id_bioguide
    /* Target date = 31-Dec of (start_year + n – 1) */
    WHERE date(lt.term_start) 
            <= date( printf('%04d-12-31',
                            CAST(strftime('%Y', c.start_date) AS INTEGER) + n - 1) )
      AND date( COALESCE(lt.term_end, '9999-12-31') )
            >= date( printf('%04d-12-31',
                            CAST(strftime('%Y', c.start_date) AS INTEGER) + n - 1) )
),

/* 6. How many of the cohort are retained for each year-n? */
retention_cnt AS (
    SELECT 
        n,
        COUNT(DISTINCT id_bioguide) AS retained_cnt
    FROM retention_raw
    GROUP BY n
)

/* 7. Final output: 20 rows, retention rate = retained / cohort_size            */
SELECT 
    nums.n                                 AS year_number,
    ROUND( COALESCE(retention_cnt.retained_cnt, 0) * 1.0 
           / cohort_size.total_cnt, 4)     AS retention_rate
FROM nums
CROSS JOIN cohort_size
LEFT JOIN retention_cnt ON retention_cnt.n = nums.n
ORDER BY nums.n;