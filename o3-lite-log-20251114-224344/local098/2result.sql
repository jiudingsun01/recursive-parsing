WITH ActorYears AS (
    -- every actor’s distinct active years
    SELECT DISTINCT
           mc.PID,
           CAST(m."year" AS INTEGER) AS yr
    FROM   M_Cast AS mc
    JOIN   Movie  AS m  ON mc.MID = m.MID
),
YearGaps AS (
    -- gap to the following active year for the same actor
    SELECT
        ay.PID,
        COALESCE(LEAD(ay.yr) OVER (PARTITION BY ay.PID ORDER BY ay.yr) - ay.yr, 0) AS gap
    FROM ActorYears AS ay
),
ActorsWithLargeGap AS (
    -- any gap larger than 3 years disqualifies the actor
    SELECT DISTINCT PID
    FROM YearGaps
    WHERE gap > 3
),
QualifiedActors AS (
    -- actors that never had a gap longer than 3 years
    SELECT DISTINCT PID
    FROM ActorYears
    WHERE PID NOT IN (SELECT PID FROM ActorsWithLargeGap)
)
SELECT COUNT(*) AS num_actors_without_large_gaps
FROM QualifiedActors;