WITH years AS (
    SELECT DISTINCT CAST("year" AS INTEGER) AS start_year
    FROM Movie
)
SELECT 
    start_year, 
    (
        SELECT COUNT(*) 
        FROM Movie 
        WHERE CAST("year" AS INTEGER) BETWEEN years.start_year AND years.start_year + 9
    ) AS total_count
FROM years
ORDER BY total_count DESC, start_year
LIMIT 1;