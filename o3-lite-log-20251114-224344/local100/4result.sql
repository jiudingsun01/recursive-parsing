WITH
-- 1. Shahrukh Khan’s Person ID
shahrukh AS (
    SELECT PID
    FROM Person
    WHERE Name LIKE '%Shahrukh%Khan%'          -- adjust if spelling differs
),
-- 2. All movies that feature Shahrukh Khan
movies_shahrukh AS (
    SELECT DISTINCT MID
    FROM M_Cast
    WHERE PID IN (SELECT PID FROM shahrukh)
),
-- 3. Actors who have appeared with Shahrukh Khan (Shahrukh-number = 1)
sn1 AS (
    SELECT DISTINCT PID
    FROM M_Cast
    WHERE MID IN (SELECT MID FROM movies_shahrukh)
      AND PID NOT IN (SELECT PID FROM shahrukh)
),
-- 4. Movies that feature any Shahrukh-number-1 actor
--    but do NOT feature Shahrukh Khan himself
movies_sn1_no_shahrukh AS (
    SELECT DISTINCT MID
    FROM M_Cast
    WHERE PID IN (SELECT PID FROM sn1)
      AND MID NOT IN (SELECT MID FROM movies_shahrukh)
),
-- 5. All actors appearing in those movies
potential_sn2 AS (
    SELECT DISTINCT PID
    FROM M_Cast
    WHERE MID IN (SELECT MID FROM movies_sn1_no_shahrukh)
),
-- 6. Shahrukh-number = 2 actors:
--    • acted with someone from sn1
--    • never acted directly with Shahrukh
sn2 AS (
    SELECT PID
    FROM potential_sn2
    WHERE PID NOT IN (SELECT PID FROM shahrukh)   -- not Shahrukh himself
      AND PID NOT IN (SELECT PID FROM sn1)        -- never co-acted with Shahrukh
)
-- 7. Final count
SELECT COUNT(*) AS num_shahrukh_number_2_actors
FROM sn2;