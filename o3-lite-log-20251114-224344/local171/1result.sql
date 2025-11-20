WITH male_la AS (
    /* male legislators who have served Louisiana at any point */
    SELECT DISTINCT l.id_bioguide
    FROM legislators         AS l
    JOIN legislators_terms   AS lt
          ON l.id_bioguide = lt.id_bioguide
    WHERE l.gender = 'M'
      AND lt.state  = 'LA'
),
first_term AS (
    /* first‐ever term-start for each of those legislators */
    SELECT lt.id_bioguide,
           MIN( DATE(lt.term_start) ) AS first_term_start
    FROM legislators_terms lt
    JOIN male_la ml ON ml.id_bioguide = lt.id_bioguide
    GROUP BY lt.id_bioguide
),
/* generate the integers 31 … 49 (years since first term) */
nums(n) AS (
    SELECT 31
    UNION ALL
    SELECT n + 1 FROM nums WHERE n < 49
),
dec_31_dates AS (
    /* build December-31 dates that are 31-49 years after first term */
    SELECT ft.id_bioguide,
           nums.n            AS years_since_first,
           DATE(
               STRFTIME('%Y', DATE(ft.first_term_start, '+' || nums.n || ' years')) || '-12-31'
           )                 AS dec31_date
    FROM first_term ft
    CROSS JOIN nums
),
active_on_dec31 AS (
    /* keep only those Dec-31 dates that fall inside one of the legislator’s LA terms */
    SELECT DISTINCT d.id_bioguide,
           d.years_since_first
    FROM dec_31_dates      AS d
    JOIN legislators_terms AS lt
          ON lt.id_bioguide = d.id_bioguide
         AND lt.state       = 'LA'
         AND DATE(d.dec31_date) BETWEEN DATE(lt.term_start) AND DATE(lt.term_end)
)
/* final aggregation */
SELECT
    years_since_first                AS years_elapsed_since_first_term,
    COUNT(DISTINCT id_bioguide)      AS num_legislators_active_on_dec31
FROM active_on_dec31
GROUP BY years_since_first
ORDER BY years_since_first;