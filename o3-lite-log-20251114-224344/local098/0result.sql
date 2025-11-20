WITH actor_years AS (
    -- list every distinct year an actor appeared in a film
    SELECT DISTINCT 
           mc.PID,
           CAST(m."year" AS INTEGER) AS yr
    FROM   "M_Cast"  mc
    JOIN   "Movie"   m  ON m.MID = mc.MID
    WHERE  m."year" GLOB '[0-9][0-9][0-9][0-9]'          -- keep only valid 4–digit years
),
year_diffs AS (
    -- for each actor, find the gap (in years) to the previous appearance
    SELECT
           PID,
           yr,
           yr - LAG(yr) OVER (PARTITION BY PID ORDER BY yr) AS diff
    FROM   actor_years
),
max_gaps AS (
    -- the longest gap in an actor’s career
    SELECT
           PID,
           MAX(diff) AS max_diff
    FROM   year_diffs
    GROUP BY PID
)
-- actors whose longest gap is less than 5 years (i.e., no 4-year span without a film)
SELECT COUNT(*) AS num_actors
FROM   max_gaps
WHERE  max_diff IS NULL              -- actors with only one credited year
   OR  max_diff < 5;                 -- longest gap ≤ 4 years