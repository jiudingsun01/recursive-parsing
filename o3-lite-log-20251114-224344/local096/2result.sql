WITH cast_info AS (
    /* For every movie count how many female and non-female (male/unknown) actors it has */
    SELECT  mc.MID,
            SUM(CASE WHEN p.Gender = 'Female'                         THEN 1 ELSE 0 END) AS female_cnt,
            SUM(CASE WHEN p.Gender <> 'Female' OR p.Gender IS NULL    THEN 1 ELSE 0 END) AS non_female_cnt
    FROM    M_Cast  mc
    JOIN    Person  p  ON mc.PID = p.PID
    GROUP BY mc.MID
),
movie_flag AS (
    /* Mark each movie as ‘exclusively female cast’ or not */
    SELECT  m.MID,
            CAST(substr(m.year, -4) AS INTEGER) AS yr,
            CASE 
                 WHEN ci.MID IS NOT NULL            -- has at least one actor
                      AND ci.non_female_cnt = 0     -- no male/unknown actors
                      AND ci.female_cnt     > 0     -- at least one female actor
                 THEN 1
                 ELSE 0
            END AS is_all_female
    FROM    Movie m
    LEFT JOIN cast_info ci ON m.MID = ci.MID
)
SELECT  yr AS year,
        COUNT(*)                                   AS total_movies,
        ROUND(SUM(is_all_female) * 100.0 / COUNT(*), 4) 
                                                  AS percentage_exclusively_female
FROM    movie_flag
GROUP BY yr
ORDER BY yr;