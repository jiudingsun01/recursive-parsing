WITH
-- 1. Shahrukh Khan’s PID
shahrukh AS (
    SELECT PID
    FROM Person
    WHERE Name LIKE '%Shahrukh%Khan%'
),

-- 2. Movies in which Shahrukh Khan acted
shahrukh_movies AS (
    SELECT DISTINCT MID
    FROM M_Cast
    WHERE PID IN (SELECT PID FROM shahrukh)
),

-- 3. Actors who acted directly with Shahrukh Khan (Shahrukh number = 1)
direct_actors AS (
    SELECT DISTINCT PID
    FROM M_Cast
    WHERE MID IN (SELECT MID FROM shahrukh_movies)
      AND PID NOT IN (SELECT PID FROM shahrukh)
),

-- 4. Actors who acted with the direct actors but never with Shahrukh himself
second_degree_actors AS (
    SELECT DISTINCT mc.PID
    FROM M_Cast mc
    JOIN M_Cast mc2
      ON mc.MID = mc2.MID         -- same movie
    WHERE mc2.PID IN (SELECT PID FROM direct_actors)  -- co-starred with a direct actor
      AND mc.PID NOT IN (SELECT PID FROM shahrukh)     -- never Shahrukh himself
      AND mc.PID NOT IN (SELECT PID FROM direct_actors) -- not a direct actor
)

-- 5. Count of actors whose Shahrukh number is exactly 2
SELECT COUNT(DISTINCT PID) AS actors_with_shahrukh_number_2
FROM second_degree_actors;