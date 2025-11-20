WITH high_rated AS (
    -- movies whose average rating is above 8
    SELECT movie_id
    FROM ratings
    WHERE avg_rating > 8
),
top_genres AS (
    -- the three genres that have the most high-rated movies
    SELECT g.genre
    FROM genre AS g
    JOIN high_rated AS h ON h.movie_id = g.movie_id
    GROUP BY g.genre
    ORDER BY COUNT(DISTINCT g.movie_id) DESC
    LIMIT 3
),
movies_in_top_genres AS (
    -- high-rated movies that belong to any of the top three genres
    SELECT DISTINCT g.movie_id
    FROM genre AS g
    JOIN top_genres AS tg ON tg.genre = g.genre
    JOIN high_rated AS h ON h.movie_id = g.movie_id
)
-- top four directors by number of such high-rated movies
SELECT n.name  AS director,
       COUNT(DISTINCT dm.movie_id) AS movie_count
FROM director_mapping AS dm
JOIN movies_in_top_genres AS m ON m.movie_id = dm.movie_id
JOIN names AS n               ON n.id        = dm.name_id
GROUP BY n.name
ORDER BY movie_count DESC, n.name
LIMIT 4;