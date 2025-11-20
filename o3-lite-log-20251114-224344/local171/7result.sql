WITH RECURSIVE
    -- 1. Numbers 31-49  (years after first term to evaluate)
    year_gaps(diff) AS (
        SELECT 31
        UNION ALL
        SELECT diff + 1
        FROM year_gaps
        WHERE diff < 49
    ),

    -- 2. Male legislators who have ever served Louisiana
    male_la_legislators AS (
        SELECT DISTINCT lt.id_bioguide
        FROM legislators_terms AS lt
        JOIN legislators      AS l
             ON l.id_bioguide = lt.id_bioguide
        WHERE l.gender = 'M'
          AND lt.state  = 'LA'
    ),

    -- 3. First term start date for each such legislator
    first_terms AS (
        SELECT lt.id_bioguide,
               MIN( DATE(lt.term_start) ) AS first_start_date
        FROM legislators_terms AS lt
        WHERE lt.id_bioguide IN (SELECT id_bioguide FROM male_la_legislators)
        GROUP BY lt.id_bioguide
    ),

    -- 4. Generate December 31 of each year that is 31-49 years after first term
    eval_dates AS (
        SELECT
            f.id_bioguide,
            g.diff                              AS years_elapsed,
            ( CAST( strftime('%Y', DATE(f.first_start_date,
                                         printf('+%d years', g.diff)) )
                    AS TEXT ) || '-12-31' )     AS eval_date
        FROM first_terms AS f
        CROSS JOIN year_gaps AS g
    ),

    -- 5. Keep the (legislator, elapsed-years) pairs where the legislator was in office on that Dec 31
    active_serving AS (
        SELECT DISTINCT
               e.years_elapsed,
               e.id_bioguide
        FROM eval_dates        AS e
        JOIN legislators_terms AS lt
              ON lt.id_bioguide = e.id_bioguide
             AND DATE(lt.term_start) <= DATE(e.eval_date)
             AND DATE(lt.term_end)   >= DATE(e.eval_date)
    )

-- 6. Count distinct legislators per exact number of years since first term
SELECT
    years_elapsed  AS years_since_first_term,
    COUNT(DISTINCT id_bioguide) AS active_legislators
FROM active_serving
GROUP BY years_elapsed
ORDER BY years_since_first_term;