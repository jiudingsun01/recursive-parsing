WITH
/* 1. Find Yash Chopra’s person-id (PID) */
yash AS (
    SELECT PID AS yash_pid
    FROM Person
    WHERE TRIM(Name) = 'Yash Chopra'
    LIMIT 1
),

/* 2. For every (actor, director) pair count the number of common films */
actor_director_counts AS (
    SELECT
        mc.PID            AS actor_pid,
        md.PID            AS director_pid,
        COUNT(*)          AS film_cnt
    FROM M_Cast     mc
    JOIN M_Director md ON mc."MID" = md."MID"
    GROUP BY mc.PID, md.PID
),

/* 3. For each actor, find:
      a) how many films they made with Yash Chopra (yash_cnt)
      b) the largest number of films they made with any *other* single director (max_other_cnt) */
actor_stats AS (
    SELECT
        adc.actor_pid,
        SUM( CASE WHEN adc.director_pid = y.yash_pid THEN adc.film_cnt ELSE 0 END )              AS yash_cnt,
        MAX( CASE WHEN adc.director_pid <> y.yash_pid THEN adc.film_cnt END )                    AS max_other_cnt
    FROM actor_director_counts adc
    CROSS JOIN yash y
    GROUP BY adc.actor_pid
)

/* 4. Count how many actors worked on more films with Yash Chopra than with any other director */
SELECT COUNT(*) AS actors_with_more_films_with_yash
FROM   actor_stats
WHERE  yash_cnt > COALESCE(max_other_cnt, 0)
       AND yash_cnt > 0;