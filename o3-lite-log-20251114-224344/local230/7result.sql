WITH
-- 1.  Movies whose average rating is above 8
high_rated_movies AS (
    SELECT movie_id
    FROM ratings
    WHERE avg_rating > 8
),

-- 2.  Genres of those high-rated movies
genres_of_high AS (
    SELECT DISTINCT g.genre,
           g.movie_id
    FROM genre AS g
    JOIN high_rated_movies AS hr
      ON hr.movie_id = g.movie_id
),

-- 3.  Find the three genres with the largest number of high-rated movies
top_three_genres AS (
    SELECT genre,
           COUNT(DISTINCT movie_id) AS movie_cnt
    FROM genres_of_high
    GROUP BY genre
    ORDER BY movie_cnt DESC
    LIMIT 3
),

-- 4.  Movies that belong to any of the top three genres
top_genre_movies AS (
    SELECT DISTINCT goh.movie_id
    FROM genres_of_high AS goh
    JOIN top_three_genres AS tg
      ON tg.genre = goh.genre
),

-- 5.  Count high-rated, top-genre movies for each director
director_movie_counts AS (
    SELECT dm.name_id              AS director_id,
           COUNT(DISTINCT dm.movie_id) AS movie_count
    FROM director_mapping AS dm
    JOIN top_genre_movies  AS tgm
      ON tgm.movie_id = dm.movie_id
    GROUP BY dm.name_id
)

-- 6.  Return the top four directors and their counts
SELECT n.name  AS director_name,
       dmc.movie_count
FROM director_movie_counts AS dmc
JOIN names AS n
  ON n.id = dmc.director_id
ORDER BY dmc.movie_count DESC,
         director_name
LIMIT 4;