WITH over_runs AS (
    /* 1.  Total runs (batsman + extras) for every over of every innings */
    SELECT
        match_id,
        innings_no,
        over_id,
        SUM(run) AS total_runs
    FROM (
        SELECT 
            match_id, 
            innings_no, 
            over_id, 
            runs_scored AS run
        FROM batsman_scored
        
        UNION ALL
        
        SELECT 
            match_id, 
            innings_no, 
            over_id, 
            extra_runs AS run
        FROM extra_runs
    )
    GROUP BY 
        match_id,
        innings_no,
        over_id
),
max_over_per_match AS (
    /* 2.  Pick the single highest-scoring over (across both innings) for each match */
    SELECT
        match_id,
        innings_no,
        over_id,
        total_runs,
        ROW_NUMBER() OVER (
            PARTITION BY match_id 
            ORDER BY total_runs DESC, innings_no, over_id
        ) AS rn
    FROM over_runs
),
top_over AS (
    SELECT
        match_id,
        innings_no,
        over_id,
        total_runs
    FROM max_over_per_match
    WHERE rn = 1
),
over_bowler AS (
    /* 3.  Fetch the bowler who delivered that over (same bowler for the whole over) */
    SELECT
        match_id,
        innings_no,
        over_id,
        MIN(bowler) AS bowler_id          -- all rows in an over have the same bowler
    FROM ball_by_ball
    GROUP BY
        match_id,
        innings_no,
        over_id
),
top_over_with_bowler AS (
    /* 4.  Attach bowler information to each match’s highest-scoring over */
    SELECT
        t.match_id,
        t.innings_no,
        t.over_id,
        t.total_runs,
        ob.bowler_id
    FROM top_over t
    LEFT JOIN over_bowler ob
      ON  t.match_id  = ob.match_id
      AND t.innings_no = ob.innings_no
      AND t.over_id   = ob.over_id
)
/* 5.  Average of those highest-over totals across all matches (rounded to 4 dp) */
SELECT 
    ROUND(AVG(total_runs), 4) AS avg_highest_over_runs
FROM top_over_with_bowler;