WITH female_legislators AS (
    -- all female legislators
    SELECT id_bioguide
    FROM legislators
    WHERE gender = 'F'
),
first_state AS (
    -- the state each female legislator first represented (term_number = 0)
    SELECT lt.id_bioguide,
           lt.state
    FROM legislators_terms AS lt
    JOIN female_legislators AS fl USING (id_bioguide)
    WHERE lt.term_number = 0
),
dec31_included AS (
    -- legislators whose *any* term included Dec 31 of at least one year
    SELECT DISTINCT lt.id_bioguide
    FROM legislators_terms AS lt
    JOIN female_legislators AS fl USING (id_bioguide)
    WHERE lt.term_end IS NOT NULL
      AND DATE(lt.term_end) >= DATE(SUBSTR(lt.term_start,1,4) || '-12-31')
)
SELECT fs.state AS state_abbrev,
       COUNT(*)  AS female_legislator_count
FROM first_state AS fs
JOIN dec31_included AS d31 USING (id_bioguide)
GROUP BY fs.state
ORDER BY female_legislator_count DESC
LIMIT 1;