WITH male_la AS (      -- 1. male legislators whose terms include Louisiana
    SELECT  l.id_bioguide,
            MIN(lt.term_start) AS first_term_start          -- earliest term start
    FROM    legislators         AS l
    JOIN    legislators_terms   AS lt
           ON lt.id_bioguide = l.id_bioguide
    WHERE   l.gender = 'M'              -- male
      AND   lt.state = 'LA'             -- Louisiana
    GROUP BY l.id_bioguide
),

-- 2. build, for every legislator, the list of “years-elapsed” (31 … 49)
--    together with the December-31 date of the corresponding calendar year
rec(years_elapsed, id_bioguide, calendar_year) AS (
    SELECT  31,
            id_bioguide,
            CAST(substr(first_term_start,1,4) AS INTEGER) + 31
    FROM    male_la
    UNION ALL
    SELECT  years_elapsed + 1,
            id_bioguide,
            calendar_year + 1
    FROM    rec
    WHERE   years_elapsed + 1 < 50               -- stop at 49 (< 50 years)
),
year_check AS (
    SELECT  id_bioguide,
            years_elapsed,
            printf('%04d-12-31', calendar_year) AS dec31_date
    FROM    rec
),

-- 3. keep only those (legislator, years_elapsed) pairs
--    where that legislator was in office on that Dec-31 date
active AS (
    SELECT  DISTINCT
            yc.id_bioguide,
            yc.years_elapsed
    FROM    year_check       AS yc
    JOIN    legislators_terms AS lt
           ON lt.id_bioguide = yc.id_bioguide
          AND yc.dec31_date BETWEEN lt.term_start AND lt.term_end
)

-- 4. final count: how many distinct legislators for each years-elapsed value
SELECT  years_elapsed,
        COUNT(DISTINCT id_bioguide) AS distinct_legislators
FROM    active
GROUP BY years_elapsed
ORDER BY years_elapsed;