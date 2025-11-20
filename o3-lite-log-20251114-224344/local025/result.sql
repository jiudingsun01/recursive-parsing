WITH per_over_runs AS (          -- collect runs from both sources
    /* batsman runs */
    SELECT match_id,
           innings_no,
           over_id,
           SUM(runs_scored) AS runs
    FROM batsman_scored
    GROUP BY match_id, innings_no, over_id

    UNION ALL

    /* extra runs */
    SELECT match_id,
           innings_no,
           over_id,
           SUM(extra_runs) AS runs
    FROM extra_runs
    GROUP BY match_id, innings_no, over_id
),
over_totals AS (                 -- total runs in every (match , innings , over)
    SELECT  match_id,
            innings_no,
            over_id,
            SUM(runs) AS total_runs
    FROM    per_over_runs
    GROUP BY match_id, innings_no, over_id
),
over_with_bowler AS (            -- attach the (single) bowler of that over
    SELECT  ot.match_id,
            ot.innings_no,
            ot.over_id,
            ot.total_runs,
            MIN(bb.bowler) AS bowler_id        -- all balls of an over have same bowler; MIN avoids dupes
    FROM    over_totals  AS ot
    JOIN    ball_by_ball AS bb
           ON  ot.match_id  = bb.match_id
           AND ot.innings_no = bb.innings_no
           AND ot.over_id   = bb.over_id
    GROUP BY ot.match_id, ot.innings_no, ot.over_id, ot.total_runs
),
max_over_per_match AS (          -- over(s) with highest runs in each match
    SELECT  o.*
    FROM    over_with_bowler AS o
    JOIN   (SELECT match_id, MAX(total_runs) AS max_runs
            FROM   over_with_bowler
            GROUP BY match_id) mx
      ON    o.match_id = mx.match_id
     AND    o.total_runs = mx.max_runs
),
one_over_per_match AS (          -- break ties by taking the earliest over
    SELECT *
    FROM   (
        SELECT m.*,
               ROW_NUMBER() OVER (PARTITION BY match_id
                                   ORDER BY innings_no, over_id) AS rn
        FROM   max_over_per_match AS m
    )
    WHERE  rn = 1
)
SELECT ROUND(AVG(total_runs), 4) AS average_highest_over_runs
FROM   one_over_per_match;