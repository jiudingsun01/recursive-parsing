WITH male_la_legislators AS (
    -- male legislators who have represented Louisiana
    SELECT l.id_bioguide
    FROM legislators         AS l
    JOIN legislators_terms   AS t
          ON l.id_bioguide = t.id_bioguide
    WHERE l.gender = 'M'
      AND t.state  = 'LA'
    GROUP BY l.id_bioguide
),
first_terms AS (
    -- first (earliest) term-start for each such legislator
    SELECT id_bioguide,
           MIN(term_start) AS first_start
    FROM   legislators_terms
    WHERE  id_bioguide IN (SELECT id_bioguide FROM male_la_legislators)
    GROUP  BY id_bioguide
),
dec31_dates AS (
    -- all December 31 dates available in the calendar table
    SELECT date
    FROM   legislation_date_dim
    WHERE  month_name = 'December'
      AND  day_of_month = 31
),
active_on_dec31 AS (
    -- each legislator’s active Dec 31 dates together with years elapsed since first term
    SELECT DISTINCT
           ft.id_bioguide,
           CAST(strftime('%Y', d.date) AS INTEGER)
             - CAST(strftime('%Y', ft.first_start) AS INTEGER) AS years_elapsed
    FROM   first_terms         AS ft
    JOIN   legislators_terms   AS t   ON t.id_bioguide = ft.id_bioguide
    JOIN   dec31_dates         AS d   ON d.date BETWEEN t.term_start AND t.term_end
)
-- final result: count of distinct legislators by exact years elapsed
SELECT
       years_elapsed                 AS years_since_first_term,
       COUNT(DISTINCT id_bioguide)   AS legislators_active
FROM   active_on_dec31
WHERE  years_elapsed > 30   -- more than 30 years
  AND  years_elapsed < 50   -- less than 50 years
GROUP  BY years_elapsed
ORDER  BY years_elapsed;