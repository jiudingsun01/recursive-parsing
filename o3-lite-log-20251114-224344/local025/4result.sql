WITH
-- 1. Runs coming from the bat
batsman_over AS (
    SELECT
        match_id,
        innings_no,
        over_id,
        SUM(runs_scored) AS runs
    FROM batsman_scored
    GROUP BY match_id, innings_no, over_id
),
-- 2. Runs coming from extras
extra_over AS (
    SELECT
        match_id,
        innings_no,
        over_id,
        SUM(extra_runs) AS runs
    FROM extra_runs
    GROUP BY match_id, innings_no, over_id
),
-- 3. Merge the two sources to get total runs in every (match-innings-over)
combined_over AS (
    SELECT
        match_id,
        innings_no,
        over_id,
        SUM(runs) AS total_runs
    FROM (
        SELECT * FROM batsman_over
        UNION ALL
        SELECT * FROM extra_over
    )
    GROUP BY match_id, innings_no, over_id
),
-- 4. Identify the bowler for each over
bowler_over AS (
    SELECT
        match_id,
        innings_no,
        over_id,
        MIN(bowler) AS bowler_id          -- every legal ball in an over is bowled by (normally) one bowler; use MIN() to fetch it
    FROM ball_by_ball
    GROUP BY match_id, innings_no, over_id
),
-- 5. Add bowler info to every over’s run aggregate
over_with_bowler AS (
    SELECT
        c.match_id,
        c.innings_no,
        c.over_id,
        c.total_runs,
        b.bowler_id
    FROM combined_over AS c
    JOIN bowler_over  AS b
          ON c.match_id  = b.match_id
         AND c.innings_no = b.innings_no
         AND c.over_id   = b.over_id
),
-- 6. For each match pick the single over with the highest total runs.
--    If several overs tie, keep the earliest (lowest innings_no, then lowest over_id).
highest_over_per_match AS (
    SELECT o1.*
    FROM over_with_bowler AS o1
    WHERE NOT EXISTS (
        SELECT 1
        FROM over_with_bowler AS o2
        WHERE o2.match_id = o1.match_id
          AND ( o2.total_runs >  o1.total_runs
                OR (o2.total_runs = o1.total_runs
                    AND (o2.innings_no < o1.innings_no
                         OR (o2.innings_no = o1.innings_no AND o2.over_id < o1.over_id))))
    )
)
-- 7. Compute the average of those highest-scoring overs
SELECT
    ROUND(AVG(total_runs), 4) AS average_highest_over_runs
FROM highest_over_per_match;