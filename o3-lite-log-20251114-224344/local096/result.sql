WITH movie_female_flag AS (
    /* Determine for every movie whether all its actors are female */
    SELECT
        m.MID,
        CAST(SUBSTR(m.year, -4) AS INTEGER) AS year,
        /* count female and non-female (male or unknown) actors */
        SUM(CASE WHEN mc.PID IS NOT NULL AND p.Gender = 'Female'                          THEN 1 ELSE 0 END) AS female_cnt,
        SUM(CASE WHEN mc.PID IS NOT NULL AND (p.Gender IS NULL OR p.Gender <> 'Female')   THEN 1 ELSE 0 END) AS non_female_cnt
    FROM Movie AS m
    LEFT JOIN M_Cast    AS mc ON mc.MID = m.MID
    LEFT JOIN Person    AS p  ON p.PID = mc.PID
    GROUP BY m.MID
),
movie_flag AS (
    /* Mark movie as 1 if it has at least one actor and all are female */
    SELECT
        year,
        CASE 
            WHEN female_cnt > 0 AND non_female_cnt = 0 THEN 1
            ELSE 0
        END AS exclusively_female
    FROM movie_female_flag
)
SELECT
    year,
    COUNT(*)                             AS total_movies,
    ROUND(100.0 * SUM(exclusively_female) / COUNT(*), 4) AS percentage_exclusively_female
FROM movie_flag
GROUP BY year
ORDER BY year;