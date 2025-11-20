WITH movie_flags AS (
    SELECT
        m."MID",
        CAST(SUBSTR(m."year", LENGTH(m."year") - 3, 4) AS INTEGER) AS year_num,
        CASE
            WHEN COUNT(mc."PID") > 0
                 AND SUM(CASE WHEN TRIM(p."Gender") = 'Female' THEN 0 ELSE 1 END) = 0
            THEN 1
            ELSE 0
        END AS exclusively_female
    FROM "Movie"      AS m
    LEFT JOIN "M_Cast" AS mc ON m."MID" = mc."MID"
    LEFT JOIN "Person" AS p  ON mc."PID" = p."PID"
    GROUP BY m."MID"
)
SELECT
    year_num AS year,
    COUNT(*) AS total_movies,
    ROUND(AVG(exclusively_female) * 100, 4) AS exclusively_female_percentage
FROM movie_flags
GROUP BY year_num
ORDER BY year_num;