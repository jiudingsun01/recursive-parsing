WITH
-- 1.  Shahrukh Khan’s PID
srk AS (
    SELECT PID
    FROM Person
    WHERE LOWER(Name) LIKE '%shah rukh khan%'
),

-- 2.  All movies in which Shahrukh Khan acted
srk_movies AS (
    SELECT DISTINCT MID
    FROM M_Cast
    WHERE PID IN (SELECT PID FROM srk)
),

-- 3.  Actors who acted directly with Shahrukh Khan  ➔  Shahrukh-number = 1
level1_actors AS (
    SELECT DISTINCT PID
    FROM M_Cast
    WHERE MID IN (SELECT MID FROM srk_movies)
      AND PID NOT IN (SELECT PID FROM srk)
),

-- 4.  Actors who acted with any level-1 actor, 
--     but never appeared in a Shahrukh Khan movie themselves  ➔  Shahrukh-number = 2
level2_actors AS (
    SELECT DISTINCT mc2.PID
    FROM M_Cast AS mc1
    JOIN M_Cast AS mc2
      ON mc1.MID = mc2.MID          -- same movie ⇒ co-actors
    WHERE mc1.PID IN (SELECT PID FROM level1_actors)   -- with a level-1 actor
      AND mc2.PID NOT IN (SELECT PID FROM srk)         -- not Shahrukh Khan
      AND mc2.PID NOT IN (SELECT PID FROM level1_actors) -- not level-1
      AND mc2.PID NOT IN (                             -- never acted with SRK
            SELECT PID FROM M_Cast
            WHERE MID IN (SELECT MID FROM srk_movies)
      )
)

-- 5.  Count of distinct actors with Shahrukh-number = 2
SELECT COUNT(*) AS num_actors_with_shahrukh_number_2
FROM level2_actors;