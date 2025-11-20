WITH female_legislators AS (
    -- All female legislators
    SELECT id_bioguide
    FROM legislators
    WHERE gender = 'F'
),
dec31_legislators AS (
    -- Female legislators who had at least one term that included Dec 31
    SELECT DISTINCT t.id_bioguide
    FROM legislators_terms t
    JOIN female_legislators f
      ON f.id_bioguide = t.id_bioguide
    WHERE date(t.term_end) >= date(substr(t.term_start, 1, 4) || '-12-31')
),
first_state AS (
    -- The state each qualifying legislator first represented
    SELECT lt.id_bioguide,
           lt.state
    FROM legislators_terms lt
    JOIN dec31_legislators d
      ON d.id_bioguide = lt.id_bioguide
    WHERE date(lt.term_start) = (
          SELECT MIN(date(term_start))
          FROM legislators_terms
          WHERE id_bioguide = lt.id_bioguide
    )
)
SELECT state AS state_abbreviation,
       COUNT(DISTINCT id_bioguide) AS female_legislator_count
FROM first_state
GROUP BY state
ORDER BY female_legislator_count DESC
LIMIT 1;