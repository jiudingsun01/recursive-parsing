WITH female_legislators AS (
    SELECT id_bioguide
    FROM legislators
    WHERE gender = 'F'
),
female_terms AS (
    SELECT lt.*
    FROM legislators_terms lt
    JOIN female_legislators fl
      ON fl.id_bioguide = lt.id_bioguide
),
terms_including_dec31 AS (
    /*  A term includes at least one Dec 31st if it spans more than one calendar year
        OR it ends on/after Dec 31 in its start year. */
    SELECT *
    FROM female_terms
    WHERE
          CAST(strftime('%Y', term_end) AS INTEGER) > CAST(strftime('%Y', term_start) AS INTEGER)
       OR (CAST(strftime('%Y', term_end) AS INTEGER) = CAST(strftime('%Y', term_start) AS INTEGER)
           AND strftime('%m-%d', term_end) >= '12-31')
),
eligible_legislators AS (
    /* Female legislators having at least one term that covers Dec 31 */
    SELECT DISTINCT id_bioguide
    FROM terms_including_dec31
),
first_terms AS (
    /* Identify the FIRST term (earliest term_start) for each eligible legislator */
    SELECT lt.id_bioguide,
           lt.state,
           lt.term_start,
           ROW_NUMBER() OVER (PARTITION BY lt.id_bioguide ORDER BY lt.term_start) AS rn
    FROM legislators_terms lt
    JOIN eligible_legislators el
      ON el.id_bioguide = lt.id_bioguide
),
first_state_per_legislator AS (
    SELECT id_bioguide, state
    FROM first_terms
    WHERE rn = 1
)
SELECT
    state                                    AS state_abbreviation,
    COUNT(*)                                 AS female_legislator_count
FROM first_state_per_legislator
GROUP BY state
ORDER BY female_legislator_count DESC, state_abbreviation
LIMIT 1;