WITH female_legislators AS (
    SELECT id_bioguide
    FROM legislators
    WHERE gender = 'F'
),
-- females whose ANY term covered December 31
dec31_females AS (
    SELECT DISTINCT t.id_bioguide
    FROM legislators_terms t
    JOIN female_legislators f
      ON f.id_bioguide = t.id_bioguide
    WHERE t.term_end >= substr(t.term_start,1,4) || '-12-31'
),
-- the state each of those legislators first represented
first_state AS (
    SELECT lt.id_bioguide,
           lt.state
    FROM legislators_terms lt
    JOIN dec31_females d
      ON d.id_bioguide = lt.id_bioguide
    WHERE lt.term_start = (
          SELECT MIN(term_start)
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