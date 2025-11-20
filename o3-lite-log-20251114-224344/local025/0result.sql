WITH over_runs AS (               -- 1.  total runs in every over  (batsmen + extras)
    SELECT
        match_id,
        innings_no,
        over_id,
        SUM(run_val) AS total_runs
    FROM (
        SELECT
            match_id,
            innings_no,
            over_id,
            runs_scored AS run_val
        FROM batsman_scored

        UNION ALL

        SELECT
            match_id,
            innings_no,
            over_id,
            extra_runs AS run_val
        FROM extra_runs
    )
    GROUP BY
        match_id, innings_no, over_id
),

max_over_each_match AS (          -- 2.  pick the single (first) highest-scoring over per match
    SELECT
        match_id,
        innings_no,
        over_id,
        total_runs,
        ROW_NUMBER() OVER (PARTITION BY match_id
                           ORDER BY total_runs DESC, innings_no, over_id) AS rn
    FROM over_runs
),
top_over AS (                     -- keep only the highest-scoring over of every match
    SELECT
        match_id,
        innings_no,
        over_id,
        total_runs
    FROM max_over_each_match
    WHERE rn = 1
),

over_bowler AS (                  -- 3.  bowler of each (match, innings, over)
    SELECT
        match_id,
        innings_no,
        over_id,
        MIN(bowler) AS bowler_id     -- all balls of an over normally share the bowler; MIN is sufficient
    FROM ball_by_ball
    GROUP BY
        match_id, innings_no, over_id
),

top_over_with_bowler AS (         -- 4.  attach bowler information to the top overs
    SELECT
        t.match_id,
        t.innings_no,
        t.over_id,
        t.total_runs,
        p.player_name   AS bowler_name
    FROM top_over t
    LEFT JOIN over_bowler ob
           ON  t.match_id  = ob.match_id
           AND t.innings_no= ob.innings_no
           AND t.over_id   = ob.over_id
    LEFT JOIN player p
           ON ob.bowler_id = p.player_id
),

final_stats AS (                  -- 5.  compute overall average of highest over totals
    SELECT
        *,
        AVG(total_runs) OVER () AS average_highest_over_runs
    FROM top_over_with_bowler
)

SELECT
    match_id,
    innings_no,
    over_id,
    bowler_name,
    total_runs        AS highest_over_runs,
    ROUND(average_highest_over_runs,4) AS avg_highest_over_runs_across_matches
FROM final_stats
ORDER BY match_id;