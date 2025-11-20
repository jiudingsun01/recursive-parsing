WITH director_movies AS (
    SELECT 
        d.name_id,
        m.id          AS movie_id,
        m.duration    AS duration,
        r.avg_rating  AS avg_rating,
        r.total_votes AS total_votes
    FROM director_mapping AS d
    JOIN movies            AS m ON d.movie_id = m.id
    LEFT JOIN ratings      AS r ON m.id = r.movie_id
),
director_stats AS (
    SELECT
        dm.name_id            AS director_id,
        COUNT(DISTINCT dm.movie_id)              AS movie_count,
        ROUND(AVG(dm.duration), 0)               AS avg_movie_duration,
        ROUND(AVG(dm.avg_rating), 2)             AS avg_rating,
        SUM(dm.total_votes)                      AS total_votes,
        MIN(dm.avg_rating)                       AS min_rating,
        MAX(dm.avg_rating)                       AS max_rating,
        SUM(dm.duration)                         AS total_movie_duration
    FROM director_movies dm
    GROUP BY dm.name_id
)
SELECT
    ds.director_id                     AS director_id,
    n.name                             AS director_name,
    ds.movie_count,
    ds.avg_movie_duration              AS avg_inter_movie_duration,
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