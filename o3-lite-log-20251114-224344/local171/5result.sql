WITH male_la_legislators AS (
    -- all male legislators who have ever represented Louisiana
    SELECT DISTINCT l.id_bioguide
    FROM legislators           AS l
    JOIN legislators_terms AS t
          ON l.id_bioguide = t.id_bioguide
    WHERE l.gender = 'M'
      AND t.state  = 'LA'
),
first_term AS (
    -- first (earliest) year each of those legislators entered office
    SELECT id_bioguide,
           MIN( CAST(strftime('%Y', term_start) AS INTEGER) ) AS first_year
    FROM legislators_terms
    WHERE id_bioguide IN (SELECT id_bioguide FROM male_la_legislators)
    GROUP BY id_bioguide
),
-- simple number generator for 31 … 49 (years after first term)
numbers(n) AS (
    SELECT 31
    UNION ALL
    SELECT n + 1 FROM numbers WHERE n < 49
),
dates_to_check AS (
    -- for every legislator, build the December-31 date for each elapsed year
    SELECT f.id_bioguide,
           n                              AS years_elapsed,
           f.first_year + n               AS check_year,
           date((f.first_year + n) || '-12-31') AS check_date
    FROM first_term AS f
    CROSS JOIN numbers
),
active_on_check_date AS (
    -- keep only those dates on which the legislator was in office
    SELECT d.years_elapsed,
           d.id_bioguide
    FROM dates_to_check AS d
    JOIN legislators_terms AS t
         ON  t.id_bioguide = d.id_bioguide
         AND t.term_start <= d.check_date
         AND t.term_end   >= d.check_date
    GROUP BY d.years_elapsed, d.id_bioguide     -- eliminate duplicate matches
)
SELECT years_elapsed                       AS years_since_first_term,
       COUNT(DISTINCT id_bioguide)         AS distinct_legislators_active
FROM active_on_check_date
GROUP BY years_elapsed
ORDER BY years_elapsed;