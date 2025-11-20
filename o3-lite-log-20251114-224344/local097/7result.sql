SELECT 
    s.start_year AS start_year, 
    COUNT(*) AS total_films
FROM (
    SELECT DISTINCT CAST(year AS INTEGER) AS start_year
    FROM Movie
) AS s
JOIN Movie AS m
    ON CAST(m.year AS INTEGER) BETWEEN s.start_year AND s.start_year + 9
GROUP BY s.start_year
ORDER BY total_films DESC, start_year ASC
LIMIT 1;