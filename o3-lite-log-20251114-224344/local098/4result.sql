WITH actor_years AS (
    -- list every distinct year an actor appeared in a movie
    SELECT
        TRIM(mc.PID)            AS PID,
        CAST(m."year" AS INT)   AS yr
    FROM M_Cast  mc
    JOIN Movie   m  ON m.MID = mc.MID
    GROUP BY PID, yr
),
actor_gaps AS (
    -- look at the distance to the next appearance year for every actor
    SELECT
        PID,
        yr,
        LEAD(yr) OVER (PARTITION BY PID ORDER BY yr) AS next_yr
    FROM actor_years
),
max_gap_per_actor AS (
    -- biggest gap (in years‐difference) for each actor
    SELECT
        PID,
        MAX(CASE WHEN next_yr IS NOT NULL THEN next_yr - yr ELSE 0 END) AS max_gap
    FROM actor_gaps
    GROUP BY PID
)
-- count actors whose longest gap is no more than 4 years (i.e., never 4 consecutive gap-years)
SELECT COUNT(*) AS num_actors
FROM   max_gap_per_actor
WHERE  max_gap <= 4;