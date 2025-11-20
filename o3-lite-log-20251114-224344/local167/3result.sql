WITH female_legislators AS (
    -- All female legislators
    SELECT id_bioguide
    FROM legislators
    WHERE gender = 'F'
),
terms_with_dec31 AS (
    -- Female legislators who had at least one term that included any December 31
    SELECT DISTINCT lt.id_bioguide
    FROM legislators_terms lt
    JOIN female_legislators fl
      ON fl.id_bioguide = lt.id_bioguide
    WHERE lt.term_start IS NOT NULL
      AND lt.term_end   IS NOT NULL
      -- The term’s end date must be on/after 31-Dec of the start year
      AND date(lt.term_end) >= date(substr(lt.term_start, 1, 4) || '-12-31')
),
first_term_state AS (
    -- Determine the first term (earliest start date) for each qualifying legislator
    SELECT lt.id_bioguide,
           lt.state
    FROM legislators_terms lt
    JOIN terms_with_dec31 t
      ON t.id_bioguide = lt.id_bioguide
    WHERE lt.term_start = (
        SELECT MIN(term_start)
        FROM legislators_terms
        WHERE id_bioguide = lt.id_bioguide
    )
)
-- Which state has the most such legislators?
SELECT state AS state_abbreviation,
       COUNT(*) AS female_legislator_count
FROM first_term_state
GROUP BY state
ORDER BY female_legislator_count DESC
LIMIT 1;