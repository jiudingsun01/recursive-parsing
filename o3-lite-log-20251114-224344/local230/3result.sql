WITH high_rated AS (
    -- movies with average rating above 8
    SELECT movie_id
    FROM ratings
    WHERE avg_rating > 8
),
genre_counts AS (
    -- count how many high-rated movies each genre has
    SELECT g.genre,
           COUNT(DISTINCT g.movie_id) AS movie_total
    FROM genre g
    JOIN high_rated hr ON hr.movie_id = g.movie_id
    GROUP BY g.genre
    ORDER BY movie_total DESC
    LIMIT 3                 -- top 3 genres
),
selected_movies AS (
    -- all high-rated movies that belong to any of the top 3 genres
    SELECT DISTINCT g.movie_id
    FROM genre g
    JOIN genre_counts gc ON gc.genre = g.genre
    JOIN high_rated hr ON hr.movie_id = g.movie_id
),
director_movie_counts AS (
    -- how many of those movies each director made
    SELECT dm.name_id,
           COUNT(DISTINCT dm.movie_id) AS movie_count
    FROM director_mapping dm
    JOIN selected_movies sm ON sm.movie_id = dm.movie_id
    GROUP BY dm.name_id
),
top_directors AS (
    -- directors with the most such movies
    SELECT name_id, movie_count
    FROM director_movie_counts
    ORDER BY movie_count DESC
    LIMIT 4                 -- top 4 directors
)
SELECT n.name AS director,
       td.movie_count
FROM top_directors td
JOIN names n ON n.id = td.name_id
ORDER BY td.movie_count DESC, n.name;