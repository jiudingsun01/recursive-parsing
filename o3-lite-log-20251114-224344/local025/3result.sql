WITH over_runs_union AS (               -- 1.  collect runs from both sources
    SELECT 
        match_id,
        innings_no,
        over_id,
        SUM(runs_scored) AS runs
    FROM batsman_scored
    GROUP BY match_id, innings_no, over_id

    UNION ALL

    SELECT 
        match_id,
        innings_no,
        over_id,
        SUM(extra_runs) AS runs
    FROM extra_runs
    GROUP BY match_id, innings_no, over_id
),

combined_over_totals AS (               -- 2.  total runs per (match, innings, over)
    SELECT
        match_id,
        innings_no,
        over_id,
        SUM(runs) AS over_total_runs
    FROM over_runs_union
    GROUP BY match_id, innings_no, over_id
),

max_over_each_match AS (                -- 3.  highest–scoring over for every match
    SELECT
        match_id,
        MAX(over_total_runs) AS max_over_runs
    FROM combined_over_totals
    GROUP BY match_id
),

max_over_with_bowler AS (               -- 4.  keep over details + bowler (first ball of that over)
    SELECT
        c.match_id,
        c.innings_no,
        c.over_id,
        c.over_total_runs          AS max_over_runs,
        (SELECT bb.bowler
         FROM ball_by_ball bb
         WHERE bb.match_id  = c.match_id
           AND bb.innings_no = c.innings_no
           AND bb.over_id    = c.over_id
         LIMIT 1)              AS bowler_id
    FROM combined_over_totals c
    JOIN max_over_each_match m
      ON  m.match_id      = c.match_id
     AND m.max_over_runs  = c.over_total_runs
)

-- 5.  average of the highest-scoring overs across all matches
SELECT ROUND(AVG(max_over_runs),4) AS average_highest_over_runs
FROM   max_over_with_bowler;