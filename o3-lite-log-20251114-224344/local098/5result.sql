WITH ActorYears AS (
    -- every distinct year in which an actor appeared
    SELECT 
        mc.PID,
        CAST(m."year" AS INTEGER) AS yr
    FROM M_Cast AS mc
    JOIN Movie  AS m  ON mc.MID = m.MID
    GROUP BY mc.PID, yr
),
YearDiffs AS (
    -- gap between the current appearance year and the previous one
    SELECT
        PID,
        yr,
        LAG(yr) OVER (PARTITION BY PID ORDER BY yr) AS prev_yr
    FROM ActorYears
),
Violations AS (
    -- actors that have any gap of 4 or more consecutive years (difference ≥ 5)
    SELECT DISTINCT PID
    FROM YearDiffs
    WHERE prev_yr IS NOT NULL
      AND (yr - prev_yr) >= 5
)
-- actors without such a gap
SELECT COUNT(DISTINCT PID) AS actors_without_4_year_gap
FROM ActorYears
WHERE PID NOT IN (SELECT PID FROM Violations);