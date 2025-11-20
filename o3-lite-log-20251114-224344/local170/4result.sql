WITH offsets(offset) AS (                -- the 6 required checkpoints (years after 1st term start)
    SELECT 0 UNION ALL SELECT 2 UNION ALL SELECT 4
    UNION ALL SELECT 6 UNION ALL SELECT 8 UNION ALL SELECT 10
),
first_term AS (                          -- earliest term-start for every legislator
    SELECT id_bioguide,
           MIN(term_start) AS first_start
    FROM legislators_terms
    GROUP BY id_bioguide
),
first_info AS (                          -- attach state belonging to that first term
    SELECT ft.id_bioguide,
           date(ft.first_start)      AS first_start,
           substr(ft.first_start,1,4) AS first_year,
           lt.state
    FROM first_term ft
    JOIN legislators_terms lt
      ON lt.id_bioguide = ft.id_bioguide
     AND lt.term_start  = ft.first_start
),
person_gender_state AS (                 -- keep only Male / Female legislators
    SELECT fi.id_bioguide,
           fi.state,
           fi.first_start,
           fi.first_year,
           CASE
               WHEN lower(l.gender) LIKE 'm%' THEN 'male'
               WHEN lower(l.gender) LIKE 'f%' THEN 'female'
           END AS gender
    FROM first_info fi
    JOIN legislators l
      ON l.id_bioguide = fi.id_bioguide
    WHERE gender IS NOT NULL
),
continuing AS (                          -- check whether each legislator is still serving on 31-Dec of offset year
    SELECT
        p.state,
        p.gender,
        o.offset,
        COUNT(*) AS still_serving_cnt
    FROM person_gender_state p
    CROSS JOIN offsets o
    WHERE EXISTS (
        SELECT 1
        FROM legislators_terms lt2
        WHERE lt2.id_bioguide = p.id_bioguide
          AND date(lt2.term_start) <= date( (CAST(p.first_year AS INT)+o.offset) || '-12-31')
          AND date(COALESCE(lt2.term_end,'9999-12-31')) >= date( (CAST(p.first_year AS INT)+o.offset) || '-12-31')
    )
    GROUP BY p.state, p.gender, o.offset
),
gender_state_good AS (                   -- gender/state combos with non-zero retention at *all* 6 checkpoints
    SELECT state,
           gender
    FROM continuing
    GROUP BY state, gender
    HAVING COUNT(DISTINCT offset) = 6
),
states_good AS (                         -- states where BOTH genders satisfied the above
    SELECT state
    FROM gender_state_good
    GROUP BY state
    HAVING COUNT(DISTINCT gender) = 2
)
SELECT DISTINCT state
FROM states_good
ORDER BY state;