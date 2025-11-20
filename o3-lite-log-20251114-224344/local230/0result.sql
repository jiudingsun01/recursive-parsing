WITH rated AS (
    SELECT movie_id
    FROM ratings
    WHERE avg_rating > 8
),
genre_counts AS (
    SELECT g.genre,
           COUNT(DISTINCT g.movie_id) AS movie_count
    FROM genre AS g
    JOIN rated AS r ON r.movie_id = g.movie_id
    GROUP BY g.genre
    ORDER BY movie_count DESC
    LIMIT 3
),
movies_top_genres AS (
    SELECT DISTINCT g.movie_id
    FROM genre AS g
    JOIN genre_counts AS gc ON gc.genre = g.genre
    JOIN rated AS r ON r.movie_id = g.movie_id
),
director_movie_counts AS (
    SELECT dm.name_id,
           COUNT(DISTINCT dm.movie_id) AS movie_count
    FROM director_mapping AS dm
    JOIN movies_top_genres AS mtg ON mtg.movie_id = dm.movie_id
    GROUP BY dm.name_id
)
SELECT n.name AS director,
       dmc.movie_count
FROM director_movie_counts AS dmc
JOIN names AS n ON n.id = dmc.name_id
ORDER BY dmc.movie_count DESC, n.name
LIMIT 4;