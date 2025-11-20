SELECT
    start_year,
    COUNT(*) AS total_count
FROM (
    SELECT DISTINCT CAST(year AS INTEGER) AS start_year
    FROM Movie
) AS years
JOIN Movie AS m
  ON CAST(m.year AS INTEGER) BETWEEN years.start_year AND years.start_year + 9
GROUP BY start_year
ORDER BY total_count DESC, start_year ASC
LIMIT 1;