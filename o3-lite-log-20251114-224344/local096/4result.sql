WITH movie_year AS (
    -- extract 4–digit year for every movie
    SELECT 
        MID,
        CAST(SUBSTR(year, -4) AS INTEGER) AS yr
    FROM Movie
),
female_only_movies AS (
    -- movies whose CAST contains no non-female actor
    SELECT DISTINCT my.MID
    FROM movie_year AS my
    WHERE NOT EXISTS (
        SELECT 1
        FROM M_Cast AS mc
        LEFT JOIN Person AS p ON mc.PID = p.PID
        WHERE mc.MID = my.MID
              -- any actor that is Male or has NULL/unspecified gender disqualifies the movie
              AND (p.Gender IS NULL OR p.Gender <> 'Female')
    )
)
SELECT
    my.yr                AS year,
    COUNT(DISTINCT my.MID)                                       AS total_movies,
    ROUND(
        100.0 * SUM(CASE WHEN fom.MID IS NOT NULL THEN 1 ELSE 0 END)
        / COUNT(DISTINCT my.MID), 4
    )                      AS female_only_percentage
FROM movie_year AS my
LEFT JOIN female_only_movies AS fom
       ON my.MID = fom.MID
GROUP BY my.yr
ORDER BY my.yr;