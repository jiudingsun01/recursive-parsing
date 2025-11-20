WITH director_movies AS (
    -- one row per director–movie pair
    SELECT DISTINCT
           dm.name_id,
           dm.movie_id
    FROM director_mapping AS dm
),
director_stats AS (
    SELECT
        dm.name_id                          AS director_id,
        COUNT(*)                            AS movie_count,
        ROUND(AVG(m.duration))              AS avg_movie_duration,
        ROUND(AVG(r.avg_rating), 2)         AS avg_rating,
        SUM(r.total_votes)                  AS total_votes,
        MIN(r.avg_rating)                   AS min_rating,
        MAX(r.avg_rating)                   AS max_rating,
        SUM(m.duration)                     AS total_movie_duration
    FROM director_movies dm
    JOIN movies   m ON m.id = dm.movie_id
    LEFT JOIN ratings r ON r.movie_id = dm.movie_id
    GROUP BY dm.name_id
)
SELECT
    ds.director_id,
    n.name                AS director_name,
    ds.movie_count,
    ds.avg_movie_duration AS avg_inter_movie_duration,
    ds.avg_rating,
    ds.total_votes,
    ds.min_rating,
    ds.max_rating,
    ds.total_movie_duration
FROM director_stats ds
JOIN names n ON n.id = ds.director_id
ORDER BY
    ds.movie_count DESC,
    ds.total_movie_duration DESC
LIMIT 9;