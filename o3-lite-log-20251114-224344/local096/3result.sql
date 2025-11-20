WITH movie_cast_data AS (
    SELECT
        m.MID,
        CAST(SUBSTR(m.year, -4) AS INTEGER) AS year,
        COUNT(p.PID) AS total_cast,
        SUM(CASE WHEN p.Gender IS NULL OR p.Gender <> 'Female' THEN 1 ELSE 0 END) AS non_female_cnt
    FROM Movie            AS m
    LEFT JOIN M_Cast      AS mc ON m.MID = mc.MID
    LEFT JOIN Person      AS p  ON mc.PID = p.PID
    GROUP BY m.MID
),
movie_exclusive_flag AS (
    SELECT
        MID,
        year,
        CASE
            WHEN total_cast > 0                    -- movie has at least one actor
                 AND non_female_cnt = 0            -- no male or unknown-gender actors
            THEN 1
            ELSE 0
        END AS exclusively_female
    FROM movie_cast_data
)
SELECT
    year,
    COUNT(*)                                        AS total_movies,
    ROUND(100.0 * SUM(exclusively_female) / COUNT(*), 4) AS exclusively_female_percentage
FROM movie_exclusive_flag
GROUP BY year
ORDER BY year;