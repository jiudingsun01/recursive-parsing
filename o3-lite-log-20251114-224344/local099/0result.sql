WITH yash AS (
    -- PID(s) of Yash Chopra
    SELECT PID
    FROM Person
    WHERE Name LIKE '%Yash Chopra%'
),
collaborations AS (
    -- how many times each actor (from M_Cast) has worked with every director (from M_Director)
    SELECT
        mc.PID  AS actor_pid,
        md.PID  AS director_pid,
        COUNT(*) AS films_together
    FROM M_Cast     mc
    JOIN M_Director md ON mc."MID" = md."MID"
    GROUP BY mc.PID, md.PID
),
actor_stats AS (
    -- for every actor: films with Yash Chopra vs. max films with any other director
    SELECT
        c.actor_pid,
        SUM(CASE WHEN c.director_pid IN (SELECT PID FROM yash)
                 THEN c.films_together ELSE 0 END)                         AS yash_films,
        MAX(CASE WHEN c.director_pid NOT IN (SELECT PID FROM yash)
                 THEN c.films_together END)                                AS other_max_films
    FROM collaborations c
    GROUP BY c.actor_pid
)
-- count actors whose collaborations with Yash Chopra exceed those with any other director
SELECT COUNT(*) AS actors_preferring_yash
FROM actor_stats
WHERE yash_films > COALESCE(other_max_films, 0)
  AND yash_films > 0;