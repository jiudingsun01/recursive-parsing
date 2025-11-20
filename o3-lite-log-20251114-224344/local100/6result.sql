WITH
-- 1.  Shahrukh Khan’s PID
sk AS (
    SELECT PID
    FROM Person
    WHERE LOWER(TRIM(Name)) LIKE '%shahrukh%'
       OR LOWER(TRIM(Name)) LIKE '%shah rukh%'
),
-- 2.  Movies in which Shahrukh Khan acted
sk_movies AS (
    SELECT DISTINCT MID
    FROM M_Cast
    WHERE PID IN (SELECT PID FROM sk)
),
-- 3.  Actors who have acted with Shahrukh Khan (Shahrukh-number = 1)
coactors1 AS (
    SELECT DISTINCT PID
    FROM M_Cast
    WHERE MID IN (SELECT MID FROM sk_movies)
      AND PID NOT IN (SELECT PID FROM sk)
),
-- 4.  All movies of those direct co-actors
coactors1_movies AS (
    SELECT DISTINCT MID
    FROM M_Cast
    WHERE PID IN (SELECT PID FROM coactors1)
),
-- 5.  Actors who acted in any of the movies from step 4,
--     excluding Shahrukh himself and his direct co-actors
actors_sn2 AS (
    SELECT DISTINCT PID
    FROM M_Cast
    WHERE MID IN (SELECT MID FROM coactors1_movies)
      AND PID NOT IN (SELECT PID FROM sk)
      AND PID NOT IN (SELECT PID FROM coactors1)
)
-- 6.  Count of actors whose Shahrukh-number is exactly 2
SELECT COUNT(*) AS num_actors_with_shahrukh_number_2
FROM actors_sn2;