WITH
-- 1. Find Yash Chopra’s PID
yash AS (
    SELECT PID AS yash_pid
    FROM Person
    WHERE TRIM(Name) = 'Yash Chopra'
),

-- 2. Count, for every (actor, director) pair, how many films they have worked on together
collab AS (
    SELECT 
        c.PID  AS actor_pid,
        d.PID  AS director_pid,
        COUNT(DISTINCT c.MID) AS films_together
    FROM M_Cast     AS c
    JOIN M_Director AS d  ON c.MID = d.MID
    GROUP BY c.PID, d.PID
),

-- 3. For every actor, find the maximum number of films with any single director
max_per_actor AS (
    SELECT 
        actor_pid,
        MAX(films_together) AS max_films
    FROM collab
    GROUP BY actor_pid
),

-- 4. Count how many directors tie for that actor’s maximum collaborations
tie_count AS (
    SELECT 
        c.actor_pid,
        COUNT(*) AS directors_with_max
    FROM collab AS c
    JOIN max_per_actor AS m
        ON m.actor_pid = c.actor_pid
       AND m.max_films = c.films_together
    GROUP BY c.actor_pid
),

-- 5. Actors whose single top-collaboration director is Yash Chopra
yc_top_actors AS (
    SELECT 
        c.actor_pid
    FROM collab AS c
    JOIN yash                ON c.director_pid = yash.yash_pid
    JOIN max_per_actor AS m  ON m.actor_pid     = c.actor_pid
                            AND m.max_films    = c.films_together     -- Yash matches the max
    JOIN tie_count     AS t  ON t.actor_pid     = c.actor_pid
                            AND t.directors_with_max = 1              -- no tie with others
)

-- 6. Final answer: how many such actors are there?
SELECT COUNT(*) AS num_actors
FROM yc_top_actors;