WITH distinct_years AS (
    SELECT DISTINCT CAST(year AS INTEGER) AS start_year
    FROM Movie
),
period_counts AS (
    SELECT
        dy.start_year,
        (
            SELECT COUNT(*)
            FROM Movie m
            WHERE CAST(m.year AS INTEGER) BETWEEN dy.start_year AND dy.start_year + 9
        ) AS total_movies
    FROM distinct_years dy
)
SELECT
    start_year,
    total_movies
FROM period_counts
ORDER BY total_movies DESC, start_year ASC
LIMIT 1;