WITH actor_years AS (
    /* every actor with every distinct year they appeared in a movie */
    SELECT DISTINCT
           mc.PID,
           CAST(m."year" AS INTEGER) AS yr
    FROM   "M_Cast"   mc
    JOIN   "Movie"    m  ON m."MID" = mc."MID"
),
ordered_years AS (
    /* order the years for every actor and look at the previous year */
    SELECT
           PID,
           yr,
           LAG(yr) OVER (PARTITION BY PID ORDER BY yr) AS prev_yr
    FROM   actor_years
),
gaps AS (
    /* compute the gap between consecutive credited years */
    SELECT
           PID,
           COALESCE(yr - prev_yr, 0) AS gap
    FROM   ordered_years
),
max_gap AS (
    /* biggest gap (in years) inside each actor’s career span */
    SELECT
           PID,
           MAX(gap) AS max_gap
    FROM   gaps
    GROUP BY PID
),
qualified_actors AS (
    /* keep only actors whose biggest gap is < 5 years
       (no four-year span without a credit) */
    SELECT PID
    FROM   max_gap
    WHERE  max_gap < 5
)
SELECT COUNT(*) AS actors_without_4year_gap
FROM   qualified_actors;