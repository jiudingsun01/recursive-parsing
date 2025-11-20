WITH
shahrukh AS (            -- Shahrukh Khan’s PID
    SELECT PID
    FROM Person
    WHERE LOWER(Name) LIKE '%shahrukh%' OR LOWER(Name) LIKE '%shah rukh%'
),
shahrukh_movies AS (     -- Movies in which Shahrukh acted
    SELECT DISTINCT MID
    FROM M_Cast
    WHERE PID IN (SELECT PID FROM shahrukh)
),
direct_coactors AS (     -- Actors who acted WITH Shahrukh (Shahrukh-number = 1)
    SELECT DISTINCT PID
    FROM M_Cast
    WHERE MID IN (SELECT MID FROM shahrukh_movies)
      AND PID NOT IN (SELECT PID FROM shahrukh)
),
second_degree_actors AS (  -- Actors who acted with a direct co-actor, but never with Shahrukh
    SELECT DISTINCT mc.PID
    FROM M_Cast mc
    WHERE mc.MID IN (
            SELECT DISTINCT MID
            FROM M_Cast
            WHERE PID IN (SELECT PID FROM direct_coactors)
          )
      AND mc.PID NOT IN (SELECT PID FROM direct_coactors)   -- exclude Shahrukh-number 1 actors
      AND mc.PID NOT IN (SELECT PID FROM shahrukh)          -- exclude Shahrukh himself
)
SELECT COUNT(DISTINCT PID) AS num_actors_with_shahrukh_number_2
FROM second_degree_actors;