WITH over_id_list AS (      -- every over that has at least one recorded run
    SELECT DISTINCT match_id, innings_no, over_id
    FROM batsman_scored
    UNION
    SELECT DISTINCT match_id, innings_no, over_id
    FROM extra_runs
),
batsman_over AS (           -- batsman-scored runs per over
    SELECT match_id, innings_no, over_id,
           SUM(runs_scored) AS bat_runs
    FROM batsman_scored
    GROUP BY match_id, innings_no, over_id
),
extra_over AS (             -- extra runs per over
    SELECT match_id, innings_no, over_id,
           SUM(extra_runs)  AS ext_runs
    FROM extra_runs
    GROUP BY match_id, innings_no, over_id
),
combined_runs AS (          -- total (bat + extra) runs per over
    SELECT ol.match_id,
           ol.innings_no,
           ol.over_id,
           COALESCE(b.bat_runs,0) + COALESCE(e.ext_runs,0) AS total_runs
    FROM over_id_list  ol
    LEFT JOIN batsman_over b
           ON b.match_id  = ol.match_id
          AND b.innings_no = ol.innings_no
          AND b.over_id   = ol.over_id
    LEFT JOIN extra_over  e
           ON e.match_id  = ol.match_id
          AND e.innings_no = ol.innings_no
          AND e.over_id   = ol.over_id
),
max_over_each_match AS (    -- the single over with highest total runs in every match
    SELECT c.*
    FROM combined_runs  c
    JOIN (
        SELECT match_id, MAX(total_runs) AS max_runs
        FROM combined_runs
        GROUP BY match_id
    ) mx
      ON mx.match_id = c.match_id
     AND mx.max_runs = c.total_runs
),
over_bowler AS (            -- bowler who delivered the over (same bowler for entire over)
    SELECT match_id, innings_no, over_id,
           MIN(bowler) AS bowler      -- any ball in the over gives the bowler; MIN() is arbitrary
    FROM ball_by_ball
    GROUP BY match_id, innings_no, over_id
),
highest_over_with_bowler AS (
    SELECT m.match_id,
           m.innings_no,
           m.over_id,
           m.total_runs,
           ob.bowler
    FROM max_over_each_match m
    LEFT JOIN over_bowler ob
           ON ob.match_id  = m.match_id
          AND ob.innings_no = m.innings_no
          AND ob.over_id   = m.over_id
)
SELECT ROUND(AVG(total_runs),4) AS average_highest_over_runs
FROM highest_over_with_bowler;