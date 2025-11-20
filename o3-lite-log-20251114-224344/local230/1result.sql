WITH
-- 1. Movies whose average rating is above 8
high_rated_movies AS (
    SELECT movie_id
    FROM ratings
    WHERE avg_rating > 8
),

-- 2. Find the three genres that have the most such high-rated movies
top_genres AS (
    SELECT
        g.genre,
        COUNT(DISTINCT g.movie_id) AS movie_cnt
    FROM genre g
    JOIN high_rated_movies hr
        ON hr.movie_id = g.movie_id
    GROUP BY g.genre
    ORDER BY movie_cnt DESC
    LIMIT 3
),

-- 3. For movies that are (a) high-rated and (b) in one of those top genres,
--    count how many distinct high-rated movies each director helmed
director_movie_counts AS (
    SELECT
        n.name,
        COUNT(DISTINCT dm.movie_id) AS movie_count
    FROM high_rated_movies hr
    JOIN genre g
        ON hr.movie_id = g.movie_id
    JOIN top_genres tg
        ON g.genre = tg.genre
    JOIN director_mapping dm
        ON hr.movie_id = dm.movie_id
    JOIN names n
        ON dm.name_id = n.id
    GROUP BY n.name
)

-- 4. Return the four directors with the highest counts
SELECT
    name,
    movie_count
FROM director_movie_counts
ORDER BY movie_count DESC, name
LIMIT 4;