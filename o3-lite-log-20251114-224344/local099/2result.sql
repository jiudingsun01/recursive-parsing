WITH yash AS (                      -- PID(s) of director Yash Chopra
    SELECT PID
    FROM Person
    WHERE TRIM(Name) = 'Yash Chopra'
),
actor_dir_counts AS (               -- films an actor has done with every director
    SELECT 
        mc.PID  AS actor_pid,
        md.PID  AS director_pid,
        COUNT(DISTINCT mc.MID) AS film_cnt
    FROM M_Cast     mc
    JOIN M_Director md ON mc.MID = md.MID
    GROUP BY mc.PID, md.PID
),
actor_yash AS (                     -- films an actor has done with Yash Chopra
    SELECT 
        actor_pid,
        SUM(film_cnt) AS yash_cnt
    FROM actor_dir_counts
    WHERE director_pid IN (SELECT PID FROM yash)
    GROUP BY actor_pid
),
actor_other_max AS (                -- actor’s highest film-count with any other director
    SELECT 
        actor_pid,
        MAX(film_cnt) AS other_max_cnt
    FROM actor_dir_counts
    WHERE director_pid NOT IN (SELECT PID FROM yash)
    GROUP BY actor_pid
)
SELECT COUNT(*)                     -- number of actors who worked more with Yash than anyone else
FROM actor_yash  y
LEFT JOIN actor_other_max o ON y.actor_pid = o.actor_pid
WHERE y.yash_cnt > COALESCE(o.other_max_cnt, 0);