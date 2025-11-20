SELECT
    start_year,
    period_count
FROM (
    SELECT
        CAST(year AS INTEGER) AS start_year,
        (
            SELECT COUNT(*)
            FROM Movie AS m2
            WHERE CAST(m2.year AS INTEGER)
                  BETWEEN CAST(m1.year AS INTEGER)
                  AND     CAST(m1.year AS INTEGER) + 9
        ) AS period_count
    FROM Movie AS m1
    GROUP BY start_year
) AS periods
ORDER BY period_count DESC, start_year
LIMIT 1;