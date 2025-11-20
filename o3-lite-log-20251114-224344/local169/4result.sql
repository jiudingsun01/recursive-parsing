WITH RECURSIVE numbers(year_offset) AS (
    /* generate integers 1 to 20 */
    SELECT 1
    UNION ALL
    SELECT year_offset + 1
    FROM numbers
    WHERE year_offset < 20
),
/* first-term start date for every legislator */
cohort AS (
    SELECT id_bioguide,
           MIN(term_start) AS first_term_start
    FROM legislators_terms
    GROUP BY id_bioguide
    HAVING first_term_start BETWEEN '1917-01-01' AND '1999-12-31'
),
/* cohort size used for rate calculation */
cohort_size AS (
    SELECT COUNT(*) AS total FROM cohort
),
/* each legislator crossed with the 20 offset years, build 31-Dec date to test */
cohort_expanded AS (
    SELECT c.id_bioguide,
           n.year_offset,
           DATE(
               SUBSTR(c.first_term_start, 1, 4) || '-12-31',
               '+' || (n.year_offset - 1) || ' years'
           ) AS check_date
    FROM cohort AS c
    CROSS JOIN numbers AS n
),
/* legislators who are still in office on the check_date */
retained AS (
    SELECT DISTINCT ce.id_bioguide,
           ce.year_offset
    FROM cohort_expanded AS ce
    JOIN legislators_terms AS lt
      ON lt.id_bioguide = ce.id_bioguide
     AND lt.term_start <= ce.check_date
     AND lt.term_end   >= ce.check_date
),
/* compute retention rate for each offset year */
retention AS (
    SELECT n.year_offset,
           ROUND(
               1.0 * COUNT(r.id_bioguide) / (SELECT total FROM cohort_size),
               4
           ) AS retention_rate
    FROM numbers AS n
    LEFT JOIN retained AS r
           ON n.year_offset = r.year_offset
    GROUP BY n.year_offset
)
/* return all 20 years in order */
SELECT year_offset AS year_number,
       COALESCE(retention_rate, 0) AS retention_rate
FROM   retention
ORDER  BY year_number;