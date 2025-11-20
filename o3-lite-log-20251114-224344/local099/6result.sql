WITH yash_pid AS (
    -- Yash Chopra’s person-id
    SELECT PID 
    FROM Person 
    WHERE Name LIKE '%Yash Chopra%' 
    LIMIT 1
),

-- how many times each actor has worked with every director
collaborations AS (
    SELECT 
        c.PID  AS actor_pid,
        d.PID  AS director_pid,
        COUNT(*) AS film_cnt
    FROM M_Cast     AS c
    JOIN M_Director AS d ON c.MID = d.MID
    GROUP BY c.PID, d.PID
),

-- for every actor: films with Yash and the highest count with any other director
actor_stats AS (
    SELECT 
        col.actor_pid,
        SUM(CASE WHEN col.director_pid = yp.PID THEN col.film_cnt ELSE 0 END)                    AS yash_cnt,
        MAX(CASE WHEN col.director_pid <> yp.PID THEN col.film_cnt ELSE 0 END)                  AS max_other_cnt
    FROM collaborations col
    CROSS JOIN yash_pid yp
    GROUP BY col.actor_pid
)

-- number of actors whose Yash collaborations exceed collaborations with any other director
SELECT COUNT(*) AS num_actors
FROM actor_stats
WHERE yash_cnt > COALESCE(max_other_cnt,0)
      AND yash_cnt > 0;