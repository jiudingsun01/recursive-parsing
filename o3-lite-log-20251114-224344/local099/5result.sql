WITH yash AS (
    /* PID of the director Yash Chopra */
    SELECT PID AS director_pid
    FROM Person
    WHERE TRIM(Name) = 'Yash Chopra'
),
actor_director_counts AS (
    /* how many films each actor has done with every director */
    SELECT
        c.PID  AS actor_pid,
        d.PID  AS director_pid,
        COUNT(DISTINCT c.MID) AS num_movies
    FROM M_Cast     AS c
    JOIN M_Director AS d
      ON c.MID = d.MID
    GROUP BY c.PID, d.PID
),
max_per_actor AS (
    /* the maximum number of collaborations an actor has with any one director */
    SELECT
        actor_pid,
        MAX(num_movies) AS max_movies
    FROM actor_director_counts
    GROUP BY actor_pid
),
ties AS (
    /* how many directors reach that maximum for the actor (to detect ties) */
    SELECT
        a.actor_pid,
        COUNT(*) AS cnt_same_max
    FROM actor_director_counts a
    JOIN max_per_actor m
      ON m.actor_pid = a.actor_pid
     AND m.max_movies = a.num_movies
    GROUP BY a.actor_pid
),
yash_collab AS (
    /* number of films each actor made with Yash Chopra */
    SELECT
        a.actor_pid,
        a.num_movies
    FROM actor_director_counts a
    JOIN yash y
      ON y.director_pid = a.director_pid
)
SELECT COUNT(*) AS actors_more_with_yash
FROM yash_collab yc
JOIN max_per_actor m
  ON m.actor_pid = yc.actor_pid
  AND m.max_movies = yc.num_movies
JOIN ties t
  ON t.actor_pid = yc.actor_pid
WHERE t.cnt_same_max = 1;   -- ensures Yash Chopra is the unique top collaborator