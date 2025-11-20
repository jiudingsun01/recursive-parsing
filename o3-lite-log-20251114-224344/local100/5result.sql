WITH
-- 1. PID of Shah Rukh Khan
srk AS (
    SELECT PID
    FROM Person
    WHERE Name LIKE '%Shah%Rukh%Khan%'      -- matches ' Shah Rukh Khan'
),

-- 2. All actors who have acted in at least one film with Shah Rukh Khan (Shahrukh number = 1)
direct_coactors AS (
    SELECT DISTINCT c2.PID
    FROM M_Cast AS c1
    JOIN srk                     ON c1.PID = srk.PID
    JOIN M_Cast AS c2            ON c1.MID = c2.MID
    WHERE c2.PID <> srk.PID
),

-- 3. Actors who have acted with any direct co-actor (candidate Shahrukh number = 2)
indirect_candidates AS (
    SELECT DISTINCT c4.PID
    FROM M_Cast AS c3
    JOIN M_Cast AS c4            ON c3.MID = c4.MID
    WHERE c3.PID IN (SELECT PID FROM direct_coactors)
      AND c4.PID NOT IN (SELECT PID FROM srk)          -- exclude Shah Rukh Khan himself
)

-- 4. Remove anyone who is a direct co-actor, leaving only actors with Shahrukh number = 2
SELECT COUNT(*) AS num_actors_with_shahrukh_number_2
FROM indirect_candidates
WHERE PID NOT IN (SELECT PID FROM direct_coactors);