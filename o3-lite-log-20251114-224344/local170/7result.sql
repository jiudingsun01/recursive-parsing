WITH first_term AS (               -- earliest term for every legislator
    SELECT 
        id_bioguide,
        MIN(term_start) AS first_start_date
    FROM legislators_terms
    GROUP BY id_bioguide
),
cohort AS (                        -- cohort: legislator, gender, first-state, first start
    SELECT 
        ft.id_bioguide,
        l.gender,
        MIN(lt.state) AS state,
        ft.first_start_date
    FROM first_term  ft
    JOIN legislators l
          ON l.id_bioguide = ft.id_bioguide
    JOIN legislators_terms lt
          ON lt.id_bioguide = ft.id_bioguide
         AND lt.term_start = ft.first_start_date
    WHERE l.gender IN ('M','F')
    GROUP BY ft.id_bioguide, l.gender, ft.first_start_date
),
intervals AS (                     -- the six required checkpoints (years after start)
    SELECT 0  AS yr UNION ALL
    SELECT 2  UNION ALL
    SELECT 4  UNION ALL
    SELECT 6  UNION ALL
    SELECT 8  UNION ALL
    SELECT 10
),
retention AS (                     -- legislators still serving at each checkpoint
    SELECT
        c.state,
        c.gender,
        i.yr                            AS interval_years,
        COUNT(DISTINCT c.id_bioguide)   AS retained_cnt
    FROM cohort        c
    CROSS JOIN intervals i
    JOIN legislators_terms lt
         ON lt.id_bioguide = c.id_bioguide
        AND lt.term_start <= (strftime('%Y',
                             date(c.first_start_date,
                                  '+'||i.yr||' years')) || '-12-31')
        AND lt.term_end   >= (strftime('%Y',
                             date(c.first_start_date,
                                  '+'||i.yr||' years')) || '-12-31')
    GROUP BY c.state, c.gender, i.yr
),
state_gender_eval AS (             -- how many of the 6 checkpoints have >0 retention
    SELECT
        state,
        gender,
        COUNT(DISTINCT interval_years) AS intervals_with_retention
    FROM retention
    GROUP BY state, gender
),
state_summary AS (                 -- states where both genders keep all 6
    SELECT
        state,
        MAX(CASE WHEN gender='M' AND intervals_with_retention=6 THEN 1 ELSE 0 END) AS male_ok,
        MAX(CASE WHEN gender='F' AND intervals_with_retention=6 THEN 1 ELSE 0 END) AS female_ok
    FROM state_gender_eval
    GROUP BY state
)
SELECT state
FROM state_summary
WHERE male_ok = 1
  AND female_ok = 1
ORDER BY state;