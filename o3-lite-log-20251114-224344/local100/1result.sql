WITH
    -- 1. Shahrukh Khan’s PID(s)
    srk_pids AS (
        SELECT PID
        FROM Person
        WHERE lower(trim(Name)) LIKE '%shahrukh%'
           OR lower(trim(Name)) LIKE '%shah rukh%'
    ),

    -- 2. All actors who have appeared in a movie with Shahrukh Khan (Shahrukh included)
    first_degree_actors AS (
        SELECT DISTINCT mc2.PID
        FROM M_Cast mc1
        JOIN srk_pids s          ON mc1.PID = s.PID          -- Shahrukh’s appearances
        JOIN M_Cast  mc2         ON mc1.MID = mc2.MID        -- co-actors in the same movie
    ),

    -- 3. Actors who have appeared with any first-degree actor,
    --    but have NOT appeared directly with Shahrukh Khan
    second_degree_actors AS (
        SELECT DISTINCT mc3.PID
        FROM M_Cast mc3
        JOIN M_Cast mc4           ON mc3.MID = mc4.MID        -- share a movie
        JOIN first_degree_actors f ON mc4.PID = f.PID         -- partner is first-degree
        WHERE mc3.PID NOT IN (SELECT PID FROM first_degree_actors)   -- not first-degree
          AND mc3.PID NOT IN (SELECT PID FROM srk_pids)              -- not Shahrukh himself
    )

-- 4. Count of actors with Shahrukh number 2
SELECT COUNT(*) AS shahrukh_number_2_count
FROM   second_degree_actors;