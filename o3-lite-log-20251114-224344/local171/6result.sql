WITH first_terms AS (
    /* First year each male Louisiana legislator began serving */
    SELECT  l.id_bioguide,
            MIN(CAST(substr(t.term_start, 1, 4) AS INTEGER)) AS first_year
    FROM   legislators          AS l
    JOIN   legislators_terms    AS t
           ON l.id_bioguide = t.id_bioguide
    WHERE  l.gender = 'M'
      AND  t.state  = 'LA'
    GROUP BY l.id_bioguide
),
/* Numbers 0-49 so we can add years to the first term year */
nums(n) AS (
    SELECT 0
    UNION ALL
    SELECT n + 1 FROM nums WHERE n < 49
),
/* Legislator–year pairs where the legislator was in office on 31-Dec
   and the year is >30 and <50 after the first term year */
serving AS (
    SELECT  ft.id_bioguide,
            n AS years_elapsed
    FROM    first_terms ft
    JOIN    nums
            ON n > 30 AND n < 50          -- only 31-49 years after start
    JOIN    legislators_terms t
            ON t.id_bioguide = ft.id_bioguide
           /* Check if 31-Dec of the target year falls within a term */
           AND date((ft.first_year + n) || '-12-31')
               BETWEEN t.term_start AND t.term_end
           AND t.state = 'LA'
)
SELECT   years_elapsed,
         COUNT(DISTINCT id_bioguide) AS legislators_active
FROM     serving
GROUP BY years_elapsed
ORDER BY years_elapsed;