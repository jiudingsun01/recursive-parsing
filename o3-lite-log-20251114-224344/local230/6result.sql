WITH high_rated AS (
    -- movies whose average rating is above 8
    SELECT movie_id
    FROM ratings
    WHERE avg_rating > 8
),
genre_counts AS (
    -- count how many high-rated movies each genre has
    SELECT g.genre,
           COUNT(DISTINCT g.movie_id) AS movie_count
    FROM genre g
    JOIN high_rated h
      ON h.movie_id = g.movie_id
    GROUP BY g.genre
    ORDER BY movie_count DESC
    LIMIT 3
),
top_genres AS (
    SELECT genre
    FROM genre_counts
),
top_movies AS (
    -- high-rated movies that belong to the top 3 genres
    SELECT DISTINCT h.movie_id
    FROM high_rated h
    JOIN genre g
      ON g.movie_id = h.movie_id
    JOIN top_genres tg
      ON tg.genre = g.genre
),
director_counts AS (
    -- how many of those movies each director made
    SELECT dm.name_id,
           COUNT(DISTINCT dm.movie_id) AS movie_count
    FROM director_mapping dm
    JOIN top_movies tm
      ON tm.movie_id = dm.movie_id
    GROUP BY dm.name_id
),
top_directors AS (
    -- top 4 directors by number of such movies
    SELECT name_id,
           movie_count
    FROM director_counts
    ORDER BY movie_count DESC
    LIMIT 4
)
SELECT n.name AS director,
       td.movie_count
FROM top_directors td
LEFT JOIN names n
  ON n.id = td.name_id
ORDER BY td.movie_count DESC,
         director;