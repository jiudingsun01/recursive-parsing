WITH actor_years AS (                 -- every actor’s distinct active years
    SELECT
        mc.PID,
        CAST(m.year AS INTEGER) AS yr
    FROM M_Cast AS mc
    JOIN Movie  AS m ON m.MID = mc.MID
    GROUP BY mc.PID, yr
),
year_gaps AS (                         -- gap between consecutive active years
    SELECT
        PID,
        LEAD(yr) OVER (PARTITION BY PID ORDER BY yr) - yr AS gap
    FROM actor_years
),
bad_actors AS (                        -- actors with a gap of 4+ empty years (gap ≥ 5)
    SELECT DISTINCT PID
    FROM year_gaps
    WHERE gap >= 5
),
good_actors AS (                       -- actors who never had such a gap
    SELECT DISTINCT PID
    FROM actor_years
    WHERE PID NOT IN (SELECT PID FROM bad_actors)
)
SELECT COUNT(*) AS num_actors_no_long_gap
FROM good_actors;