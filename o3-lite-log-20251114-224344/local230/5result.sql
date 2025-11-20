WITH high_rated_movies AS (
    SELECT movie_id
    FROM ratings
    WHERE avg_rating > 8
),
high_rated_genres AS (
    SELECT g.movie_id,
           g.genre
    FROM genre AS g
    JOIN high_rated_movies AS hrm
      ON g.movie_id = hrm.movie_id
),
top_genres AS (
    SELECT genre,
           COUNT(DISTINCT movie_id) AS movie_cnt
    FROM high_rated_genres
    GROUP BY genre
    ORDER BY movie_cnt DESC
    LIMIT 3
),
director_counts AS (
    SELECT dm.name_id,
           COUNT(DISTINCT dm.movie_id) AS movie_count
    FROM director_mapping AS dm
    JOIN high_rated_genres AS hrg
      ON dm.movie_id = hrg.movie_id
    JOIN top_genres AS tg
      ON hrg.genre = tg.genre
    GROUP BY dm.name_id
)
SELECT n.name  AS director,
       dc.movie_count
FROM director_counts AS dc
JOIN names AS n
  ON dc.name_id = n.id
ORDER BY dc.movie_count DESC,
         director
LIMIT 4;