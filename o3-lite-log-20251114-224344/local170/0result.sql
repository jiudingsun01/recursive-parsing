WITH first_terms AS (
    /* First term start date for every legislator */
    SELECT id_bioguide,
           MIN(date(term_start)) AS first_start
    FROM legislators_terms
    GROUP BY id_bioguide
),
first_term_state AS (
    /* State associated with that first term start */
    SELECT ft.id_bioguide,
           ft.first_start,
           lt.state
    FROM first_terms ft
    JOIN legislators_terms lt
      ON lt.id_bioguide = ft.id_bioguide
     AND date(lt.term_start) = ft.first_start
),
legis AS (
    /* Add gender, keep only Male / Female records */
    SELECT l.id_bioguide,
           l.gender,
           fts.state,
           fts.first_start
    FROM legislators l
    JOIN first_term_state fts
      ON fts.id_bioguide = l.id_bioguide
    WHERE l.gender IN ('M','F')
),
offsets(k) AS (
    /* Required evaluation offsets (in years) */
    VALUES (0),(2),(4),(6),(8),(10)
),
retention AS (
    /* For every state-gender-offset compute how many legislators
       are still serving on 31-Dec of the offset year */
    SELECT
        le.state,
        le.gender,
        o.k,
        COUNT(DISTINCT le.id_bioguide) AS retained_cnt
    FROM legis            AS le
    JOIN offsets          AS o
    JOIN legislators_terms AS lt
      ON lt.id_bioguide = le.id_bioguide
    WHERE date(lt.term_start) 
              <= date(strftime('%Y', date(le.first_start,
                                          printf('+%d years', o.k)))
                       || '-12-31')
      AND date(lt.term_end)   
              >= date(strftime('%Y', date(le.first_start,
                                          printf('+%d years', o.k)))
                       || '-12-31')
    GROUP BY le.state, le.gender, o.k
),
retention_ok AS (
    /* Keep state-gender pairs whose retention count is > 0
       for ALL six checkpoints */
    SELECT state,
           gender
    FROM retention
    WHERE retained_cnt > 0
    GROUP BY state, gender
    HAVING COUNT(DISTINCT k) = 6
)
SELECT DISTINCT state
FROM retention_ok
GROUP BY state
HAVING COUNT(DISTINCT gender) = 2   -- need BOTH male and female cohorts
ORDER BY state;