WITH yash(pid) AS (
    SELECT PID
    FROM Person
    WHERE TRIM(Name) = 'Yash Chopra'
    LIMIT 1
),
-- count of films for every (actor , director) pair
actor_director_cnt AS (
    SELECT 
        mc.PID  AS actor_pid,
        md.PID  AS director_pid,
        COUNT(*) AS film_cnt
    FROM M_Cast mc
    JOIN M_Director md ON mc."MID" = md."MID"
    GROUP BY mc.PID , md.PID
),
-- for each actor collect: films with Yash, and max films with any other director
actor_stats AS (
    SELECT
        adc.actor_pid,
        SUM(CASE WHEN adc.director_pid = y.pid THEN adc.film_cnt ELSE 0 END)          AS yash_cnt,
        MAX(CASE WHEN adc.director_pid <> y.pid THEN adc.film_cnt END)                AS max_other_cnt
    FROM actor_director_cnt adc
    CROSS JOIN yash y
    GROUP BY adc.actor_pid
)
SELECT COUNT(*) AS num_actors
FROM actor_stats
WHERE yash_cnt > COALESCE(max_other_cnt, 0);