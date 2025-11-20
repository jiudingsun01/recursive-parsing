WITH movie_years AS (
    -- Extract the numeric year of every movie
    SELECT CAST(SUBSTR("year", 1, 4) AS INTEGER) AS movie_year
    FROM Movie
    WHERE "year" IS NOT NULL
),
start_years AS (
    -- Every distinct year can be the start of a 10-year period
    SELECT DISTINCT movie_year AS start_year
    FROM movie_years
)
SELECT
    s.start_year,
    (
        SELECT COUNT(*)
        FROM movie_years m
        WHERE m.movie_year BETWEEN s.start_year AND s.start_year + 9
    ) AS total_count
FROM start_years s
ORDER BY total_count DESC, start_year
LIMIT 1;