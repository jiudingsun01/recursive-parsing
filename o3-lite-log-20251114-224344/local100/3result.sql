WITH
-- 1.  Shahrukh Khan’s PID
shahrukh AS (
    SELECT PID
    FROM Person
    WHERE lower(trim(Name)) LIKE '%shah rukh khan%'
),

-- 2.  All actors who have acted WITH Shahrukh (Shahrukh number = 1)
d1_actors AS (
    SELECT DISTINCT mc2.PID
    FROM M_Cast mc1
    JOIN M_Cast mc2
      ON mc1.MID = mc2.MID
    WHERE mc1.PID IN (SELECT PID FROM shahrukh)
      AND mc2.PID NOT IN (SELECT PID FROM shahrukh)
),

-- 3.  Candidates for Shahrukh number = 2
d2_candidates AS (
    SELECT DISTINCT mc3.PID
    FROM M_Cast mc1
    JOIN M_Cast mc3
      ON mc1.MID = mc3.MID
    WHERE mc1.PID IN (SELECT PID FROM d1_actors)   -- acted with a d1 actor
      AND mc3.PID NOT IN (SELECT PID FROM shahrukh) -- not Shahrukh himself
      AND mc3.PID NOT IN (SELECT PID FROM d1_actors) -- not already distance-1
),

-- 4.  Remove anyone who has also acted directly with Shahrukh
distance_2 AS (
    SELECT PID
    FROM d2_candidates
    WHERE PID NOT IN (
        SELECT DISTINCT mc2.PID
        FROM M_Cast mc1
        JOIN M_Cast mc2
          ON mc1.MID = mc2.MID
        WHERE mc1.PID IN (SELECT PID FROM shahrukh)  -- any film with Shahrukh
    )
)

-- 5.  Final answer: how many distinct actors have Shahrukh number = 2
SELECT COUNT(DISTINCT PID) AS actors_with_shahrukh_number_2
FROM distance_2;