WITH male_la AS (
    -- Male legislators who have served Louisiana and their first-term start date
    SELECT
        lt.id_bioguide,
        MIN(lt.term_start) AS first_start
    FROM legislators_terms lt
    JOIN legislators l
        ON l.id_bioguide = lt.id_bioguide
    WHERE l.gender = 'M'
      AND lt.state  = 'LA'
    GROUP BY lt.id_bioguide
),
years_serving AS (
    -- Each legislator on duty for every Dec-31 that falls inside any of their terms
    SELECT DISTINCT
        m.id_bioguide,
        CAST(SUBSTR(d.date, 1, 4) AS INTEGER) 
          - CAST(SUBSTR(m.first_start, 1, 4) AS INTEGER) AS years_elapsed
    FROM male_la            AS m
    JOIN legislators_terms  AS lt
         ON lt.id_bioguide = m.id_bioguide
    JOIN legislation_date_dim AS d
         ON d.month_name = 'December'
        AND d.day_of_month = 31
        AND d.date >= lt.term_start
        AND d.date <= IFNULL(lt.term_end, '9999-12-31')
)
-- Count distinct legislators by exact years elapsed (>30 and <50)
SELECT
    years_elapsed,
    COUNT(DISTINCT id_bioguide) AS num_legislators
FROM years_serving
WHERE years_elapsed > 30
  AND years_elapsed < 50
GROUP BY years_elapsed
ORDER BY years_elapsed;