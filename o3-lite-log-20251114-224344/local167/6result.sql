WITH female_legislators AS (
    -- all female legislators
    SELECT id_bioguide
    FROM legislators
    WHERE gender = 'F'
),
terms_including_dec31 AS (
    /* terms that include December 31 of their start year          */
    /* (i.e. the term covers 31-Dec of at least one year in term)  */
    SELECT lt.*
    FROM legislators_terms lt
    JOIN female_legislators fl
          ON lt.id_bioguide = fl.id_bioguide
    WHERE date(lt.term_end) >= date(substr(lt.term_start,1,4) || '-12-31')
),
first_state_per_legislator AS (
    /* find the FIRST term (earliest term_start) for each female legislator
       and take its state as the state they first represented       */
    SELECT lt.id_bioguide,
           lt.state
    FROM legislators_terms lt
    JOIN (
        SELECT id_bioguide,
               MIN(term_start) AS first_start
        FROM legislators_terms
        WHERE id_bioguide IN (SELECT id_bioguide FROM female_legislators)
        GROUP BY id_bioguide
    ) fs
      ON lt.id_bioguide = fs.id_bioguide
     AND lt.term_start   = fs.first_start
),
qualified_legislators AS (
    /* female legislators whose ANY term included a Dec-31          */
    SELECT DISTINCT fsp.id_bioguide,
                    fsp.state
    FROM first_state_per_legislator fsp
    JOIN terms_including_dec31 t31
         ON fsp.id_bioguide = t31.id_bioguide
)
SELECT state                AS state_abbreviation,
       COUNT(*)             AS female_legislator_count
FROM   qualified_legislators
GROUP  BY state
ORDER  BY female_legislator_count DESC
LIMIT  1;