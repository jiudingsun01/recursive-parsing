WITH RECURSIVE
    -- 1. Numbers 31-49 (years after first term)
    nums(n) AS (
        VALUES (31)
        UNION ALL
        SELECT n + 1 FROM nums WHERE n < 49
    ),

    -- 2. Male legislators who have served Louisiana and their first-term start date
    male_la AS (
        SELECT  l.id_bioguide,
                MIN(lt.term_start) AS first_start
        FROM    legislators         AS l
        JOIN    legislators_terms  AS lt
                   ON l.id_bioguide = lt.id_bioguide
        WHERE   l.gender = 'M'
          AND   lt.state = 'LA'
        GROUP BY l.id_bioguide
    ),

    -- 3. For each legislator and each n (31-49), build the Dec-31 date n years after first term
    dec31_checks AS (
        SELECT  ml.id_bioguide,
                n                       AS years_elapsed,
                printf('%04d-12-31',
                       CAST(strftime('%Y', ml.first_start) AS INTEGER) + n) AS check_date
        FROM    male_la AS ml
        CROSS JOIN nums
    ),

    -- 4. Keep only those (legislator, years_elapsed) pairs where the legislator was in office on that Dec-31
    active_on_dec31 AS (
        SELECT  d.years_elapsed,
                d.id_bioguide
        FROM    dec31_checks AS d
        JOIN    legislators_terms AS lt
                   ON  lt.id_bioguide = d.id_bioguide
                   AND date(d.check_date) BETWEEN
                       date(lt.term_start)
                       AND date(COALESCE(lt.term_end, '9999-12-31'))
        GROUP BY d.years_elapsed, d.id_bioguide
    )

-- 5. Count distinct legislators active for each exact years-elapsed value
SELECT   years_elapsed            AS years_since_first_term,
         COUNT(DISTINCT id_bioguide) AS active_legislators
FROM     active_on_dec31
GROUP BY years_elapsed
ORDER BY years_elapsed;