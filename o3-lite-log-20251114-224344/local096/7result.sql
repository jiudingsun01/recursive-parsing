WITH YearMovies AS (
    -- get every movie with its production year as an integer
    SELECT 
        "MID",
        CAST(substr("year", -4) AS INTEGER) AS yr
    FROM Movie
),
FemaleOnlyMovies AS (
    /* A movie is “exclusively-female” if every actor appearing
       in its cast is marked as “Female”.
       Any actor whose gender is ‘Male’, ‘None’, NULL, or anything
       other than ‘Female’ disqualifies the movie. */
    SELECT mc."MID"
    FROM M_Cast mc
    JOIN Person p ON mc."PID" = p."PID"
    GROUP BY mc."MID"
    HAVING SUM(
              CASE 
                  WHEN IFNULL(p."Gender", '') = 'Female' THEN 0   -- ok
                  ELSE 1                                          -- non-female found
              END
          ) = 0                      -- keep only movies with no non-female actors
)
SELECT 
    ym.yr                       AS year,
    COUNT(*)                    AS total_movies,
    ROUND(
        SUM(CASE WHEN fo."MID" IS NOT NULL THEN 1 ELSE 0 END) 
        * 100.0 / COUNT(*),     -- percentage calculation
        4
    )                           AS exclusively_female_percentage
FROM YearMovies AS ym
LEFT JOIN FemaleOnlyMovies AS fo
       ON ym."MID" = fo."MID"
GROUP BY ym.yr
ORDER BY ym.yr;