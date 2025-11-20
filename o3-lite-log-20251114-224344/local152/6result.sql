WITH dir_movies AS (
    -- every movie each director has made together with year, duration and rating info
    SELECT 
        dm.name_id,
        m.id         AS movie_id,
        m.year,
        m.duration,
        r.avg_rating,
        r.total_votes
    FROM director_mapping AS dm
    JOIN movies            AS m ON m.id = dm.movie_id
    LEFT JOIN ratings      AS r ON r.movie_id = m.id
),
gaps AS (
    -- year–to–year gaps between successive movies for every director
    SELECT
        name_id,
        year - LAG(year) OVER (PARTITION BY name_id ORDER BY year) AS gap
    FROM dir_movies
),
avg_gap AS (
    -- average inter–movie gap (rounded to nearest integer)
    SELECT
        name_id,
        ROUND(AVG(gap)) AS avg_inter_movie_duration
    FROM gaps
    WHERE gap IS NOT NULL
    GROUP BY name_id
),
director_stats AS (
    -- aggregate movie, rating and duration statistics per director
    SELECT
        dm.name_id,
        COUNT(*)                         AS movie_count,
        ROUND(AVG(dm.avg_rating), 2)     AS avg_rating,
        SUM(dm.total_votes)              AS total_votes,
        MIN(dm.avg_rating)               AS min_rating,
        MAX(dm.avg_rating)               AS max_rating,
        SUM(dm.duration)                 AS total_movie_duration
    FROM dir_movies dm
    GROUP BY dm.name_id
)
SELECT
    ds.name_id            AS director_id,
    n.name                AS director_name,
    ds.movie_count,
    ag.avg_inter_movie_duration,
    ds.avg_rating,
    ds.total_votes,
    ds.min_rating,
    ds.max_rating,
    ds.total_movie_duration
FROM director_stats ds
LEFT JOIN avg_gap ag ON ag.name_id = ds.name_id
LEFT JOIN names  n  ON n.id = ds.name_id
ORDER BY 
    ds.movie_count DESC,
    ds.total_movie_duration DESC
LIMIT 9;