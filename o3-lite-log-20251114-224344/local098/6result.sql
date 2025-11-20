WITH actor_years AS (
    /* 1.  Get every distinct year in which each actor had a movie credit */
    SELECT mc.PID,
           CAST(m.year AS INTEGER) AS yr
    FROM M_Cast AS mc
    JOIN Movie  AS m ON mc.MID = m.MID
    GROUP BY mc.PID, yr
),
year_diffs AS (
    /* 2.  For each actor, compute the gap to the previous credited year */
    SELECT
        PID,
        yr,
        yr - LAG(yr) OVER (PARTITION BY PID ORDER BY yr) AS diff
    FROM actor_years
),
max_gap AS (
    /* 3.  Find the maximum gap (in years) for every actor */
    SELECT
        PID,
        MAX(COALESCE(diff,0)) AS max_diff
    FROM year_diffs
    GROUP BY PID
)
/* 4.  Count actors whose maximum gap is at most 4 years
       (i.e., never four consecutive years without a movie) */
SELECT COUNT(*) AS actors_without_long_gap
FROM max_gap
WHERE max_diff <= 4;