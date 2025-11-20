WITH credits AS (
    -- every distinct year an actor appeared in a movie
    SELECT
        mc.PID,
        CAST(m."year" AS INTEGER) AS yr
    FROM M_Cast AS mc
    JOIN Movie  AS m ON mc.MID = m.MID
    GROUP BY mc.PID, yr
),
gaps AS (
    -- difference between successive appearance years for each actor
    SELECT
        PID,
        LEAD(yr) OVER (PARTITION BY PID ORDER BY yr) - yr AS gap
    FROM credits
),
bad_actors AS (
    -- actors who ever had a gap of 4 or more consecutive years (i.e. diff ≥ 5)
    SELECT DISTINCT PID
    FROM gaps
    WHERE gap >= 5
),
good_actors AS (
    -- actors with no such gap
    SELECT DISTINCT PID
    FROM credits
    WHERE PID NOT IN (SELECT PID FROM bad_actors)
)
-- number of actors who never had a gap longer than 3 consecutive years
SELECT COUNT(*) AS num_actors
FROM good_actors;