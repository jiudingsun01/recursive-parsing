WITH yash_pid AS (
    SELECT PID AS pid
    FROM Person
    WHERE TRIM(Name) = 'Yash Chopra'
),
/* number of movies each actor has done with every director */
actor_dir_counts AS (
    SELECT MC.PID        AS actor_pid,
           MD.PID        AS director_pid,
           COUNT(DISTINCT MC.MID) AS movie_count
    FROM   M_Cast     MC
    JOIN   M_Director MD ON MC.MID = MD.MID
    GROUP  BY MC.PID, MD.PID
),
/* movies each actor has done with Yash Chopra */
actor_yash AS (
    SELECT adc.actor_pid,
           adc.movie_count AS yash_movies
    FROM   actor_dir_counts adc
    JOIN   yash_pid y ON adc.director_pid = y.pid
),
/* actor’s maximum movies with any director other than Yash Chopra */
actor_max_other AS (
    SELECT adc.actor_pid,
           MAX(adc.movie_count) AS max_other
    FROM   actor_dir_counts adc
    JOIN   yash_pid y
      ON   adc.director_pid <> y.pid
    GROUP  BY adc.actor_pid
)
/* count actors whose collaborations with Yash Chopra exceed collaborations with any other director */
SELECT COUNT(*) AS num_actors
FROM   actor_yash y
LEFT JOIN actor_max_other o ON y.actor_pid = o.actor_pid
WHERE  y.yash_movies > IFNULL(o.max_other, 0);