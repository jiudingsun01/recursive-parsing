WITH movie_year AS (
    -- keep one row per movie with a clean numeric year
    SELECT
        MID,
        CAST(substr(year, -4) AS INTEGER) AS yr
    FROM Movie
),
exclusive_female_movies AS (
    /*  A movie is “exclusively-female” if
        1) it has at least one cast member, and
        2) every cast member’s Gender = 'Female'              */
    SELECT
        my.MID
    FROM movie_year AS my
    JOIN M_Cast  AS mc ON mc.MID = my.MID
    JOIN Person  AS p  ON p.PID = mc.PID
    GROUP BY my.MID
    HAVING
        SUM(CASE WHEN TRIM(p.Gender) = 'Female' THEN 0 ELSE 1 END) = 0      -- no non-female
        AND SUM(CASE WHEN TRIM(p.Gender) = 'Female' THEN 1 ELSE 0 END) > 0  -- at least one female
)
SELECT
    my.yr                   AS year,
    COUNT(DISTINCT my.MID)  AS total_movies,
    ROUND(
        100.0 * SUM(CASE WHEN ef.MID IS NOT NULL THEN 1 ELSE 0 END)
        / COUNT(DISTINCT my.MID),
        4
    )                       AS percent_exclusively_female
FROM movie_year AS my
LEFT JOIN exclusive_female_movies AS ef
       ON ef.MID = my.MID
GROUP BY my.yr
ORDER BY my.yr;