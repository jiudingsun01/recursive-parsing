WITH high_rated AS (
    SELECT movie_id
    FROM ratings
    WHERE avg_rating > 8
),
top_genres AS (
    SELECT g.genre,
           COUNT(DISTINCT g.movie_id) AS movies_above_8
    FROM genre AS g
    JOIN high_rated AS hr ON hr.movie_id = g.movie_id
    GROUP BY g.genre
    ORDER BY movies_above_8 DESC
    LIMIT 3
),
selected_movies AS (
    -- Movies that are rated > 8 AND belong to one of the top-3 genres
    SELECT DISTINCT g.movie_id
    FROM genre AS g
    JOIN top_genres AS tg ON tg.genre = g.genre
    JOIN high_rated AS hr ON hr.movie_id = g.movie_id
),
director_counts AS (
    SELECT dm.name_id,
           COUNT(DISTINCT dm.movie_id) AS movie_cnt
    FROM director_mapping AS dm
    JOIN selected_movies AS sm ON sm.movie_id = dm.movie_id
    GROUP BY dm.name_id
),
top_directors AS (
    SELECT name_id, movie_cnt
    FROM director_counts
    ORDER BY movie_cnt DESC, name_id
    LIMIT 4
)
SELECT n.name AS director,
       td.movie_cnt AS movies_above_8_in_top_genres
FROM top_directors AS td
JOIN names AS n ON n.id = td.name_id
ORDER BY td.movie_cnt DESC, director;