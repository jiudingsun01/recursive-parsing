WITH dec31_female AS (
    -- Female legislators having at least one term that included Dec 31
    SELECT DISTINCT lt.id_bioguide
    FROM legislators_terms lt
    JOIN legislators l
      ON l.id_bioguide = lt.id_bioguide
    WHERE l.gender = 'F'
      AND (
              CAST(substr(lt.term_end ,1,4) AS INTEGER) 
            > CAST(substr(lt.term_start,1,4) AS INTEGER)       -- spans more than one year
           OR lt.term_end >= substr(lt.term_end,1,4) || '-12-31' -- ends on/after Dec-31 of the same year
          )
),
first_state AS (
    -- First state represented by each of those legislators
    SELECT DISTINCT lt.id_bioguide,
           lt.state
    FROM legislators_terms lt
    JOIN dec31_female df
      ON df.id_bioguide = lt.id_bioguide
    WHERE lt.term_start = (
        SELECT MIN(term_start)
        FROM legislators_terms
        WHERE id_bioguide = lt.id_bioguide
    )
)
SELECT state AS state_abbreviation,
       COUNT(id_bioguide) AS female_legislator_count
FROM first_state
GROUP BY state
ORDER BY female_legislator_count DESC
LIMIT 1;