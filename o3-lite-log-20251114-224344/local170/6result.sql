WITH first_terms AS (
    /* 1.  First term start date for every legislator                    */
    SELECT 
        id_bioguide,
        MIN(term_start) AS first_start
    FROM legislators_terms
    GROUP BY id_bioguide
),
first_terms_state AS (
    /* 2.  State associated with that very first term                    */
    SELECT 
        ft.id_bioguide,
        ft.first_start,
        lt.state
    FROM first_terms ft
    JOIN legislators_terms lt
          ON lt.id_bioguide = ft.id_bioguide
         AND lt.term_start = ft.first_start
),
legis AS (
    /* 3.  Add gender information, keep only M & F                       */
    SELECT 
        l.id_bioguide,
        l.gender,
        fts.state,
        DATE(fts.first_start) AS first_start
    FROM legislators l
    JOIN first_terms_state fts
         ON fts.id_bioguide = l.id_bioguide
    WHERE l.gender IN ('M','F')
),
offsets(o) AS (
    /* 4.  Required time-offsets in years                                */
    VALUES (0),(2),(4),(6),(8),(10)
),
retained AS (
    /* 5.  Legislators who are still serving at every given offset       */
    SELECT 
        lg.state,
        lg.gender,
        off.o AS offset_years
    FROM legis lg
    CROSS JOIN offsets off
    WHERE EXISTS (
          SELECT 1
          FROM legislators_terms lt
          WHERE lt.id_bioguide = lg.id_bioguide
            AND DATE(lt.term_start) 
                <= DATE(lg.first_start, printf('+%d years', off.o))
            AND DATE(COALESCE(lt.term_end,'9999-12-31')) 
                >= DATE(lg.first_start, printf('+%d years', off.o))
    )
),
gender_state_ok AS (
    /* 6.  States whose male OR female cohort keeps at least one member  */
    /*     at ALL 6 requested offsets                                    */
    SELECT 
        state,
        gender
    FROM retained
    GROUP BY state, gender
    HAVING COUNT(DISTINCT offset_years) = 6          -- non-zero at 0-10 yrs
),
final_states AS (
    /* 7.  Keep only states passing the test for BOTH genders            */
    SELECT state
    FROM gender_state_ok
    GROUP BY state
    HAVING COUNT(DISTINCT gender) = 2                -- M and F
)
SELECT DISTINCT state
FROM final_states
ORDER BY state;