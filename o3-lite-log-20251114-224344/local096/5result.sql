WITH movie_non_female AS (
    /* For every movie, count how many cast members are not female */
    SELECT
        mc."MID",
        SUM(CASE WHEN p."Gender" = 'Female' THEN 0 ELSE 1 END) AS non_female_cnt,
        COUNT(*) AS total_cast
    FROM "M_Cast" AS mc
    JOIN "Person"  AS p  ON mc."PID" = p."PID"
    GROUP BY mc."MID"
),
movie_flag AS (
    /* Mark each movie as “exclusively-female” when it has cast rows
       and none of those rows is non-female */
    SELECT
        m."MID",
        CAST(substr(m."year", -4) AS INTEGER) AS yr,
        CASE
            WHEN mnf.total_cast IS NOT NULL        -- movie has cast
                 AND mnf.non_female_cnt = 0        -- all cast are female
            THEN 1
            ELSE 0
        END AS all_female_flag
    FROM "Movie" AS m
    LEFT JOIN movie_non_female AS mnf
           ON m."MID" = mnf."MID"
)
SELECT
    yr AS year,
    COUNT(*)                                   AS total_movies,
    ROUND( SUM(all_female_flag) * 100.0
           / COUNT(*), 4)                      AS percent_exclusively_female
FROM movie_flag
GROUP BY yr
ORDER BY yr;