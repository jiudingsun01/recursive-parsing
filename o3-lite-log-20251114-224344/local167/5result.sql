WITH female_legislators AS (
    SELECT id_bioguide
    FROM legislators
    WHERE gender = 'F'
),
dec31_service AS (
    -- Female legislators whose ANY term includes December 31st
    SELECT DISTINCT id_bioguide
    FROM legislators_terms
    WHERE id_bioguide IN (SELECT id_bioguide FROM female_legislators)
      AND term_end >= (SUBSTR(term_start, 1, 4) || '-12-31')
),
first_state AS (
    -- State each qualified legislator first represented
    SELECT lt.id_bioguide,
           lt.state
    FROM legislators_terms lt
    JOIN dec31_service d
      ON d.id_bioguide = lt.id_bioguide
    JOIN (
        SELECT id_bioguide,
               MIN(term_start) AS first_start
        FROM legislators_terms
        GROUP BY id_bioguide
    ) fs
      ON fs.id_bioguide = lt.id_bioguide
     AND fs.first_start = lt.term_start
),
state_totals AS (
    SELECT state,
           COUNT(DISTINCT id_bioguide) AS female_count
    FROM first_state
    GROUP BY state
)
SELECT state AS state_abbreviation,
       female_count
FROM state_totals
ORDER BY female_count DESC,
         state_abbreviation
LIMIT 1;