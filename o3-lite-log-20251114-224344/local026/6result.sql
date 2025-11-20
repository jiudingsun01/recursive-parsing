WITH ball_data AS (
    /*Runs given away by every bowler for every ball*/
    SELECT  bb.match_id,
            bb.innings_no,
            bb.over_id,
            bb.bowler,
            COALESCE(bs.runs_scored,0) + COALESCE(er.extra_runs,0)   AS runs
    FROM    ball_by_ball  bb
    LEFT JOIN batsman_scored bs
           ON bs.match_id   = bb.match_id
          AND bs.over_id    = bb.over_id
          AND bs.ball_id    = bb.ball_id
          AND bs.innings_no = bb.innings_no
    LEFT JOIN extra_runs   er
           ON er.match_id   = bb.match_id
          AND er.over_id    = bb.over_id
          AND er.ball_id    = bb.ball_id
          AND er.innings_no = bb.innings_no
),
over_runs AS (
    /*Total runs conceded in every over (assumes one bowler per over)*/
    SELECT  match_id,
            innings_no,
            over_id,
            MIN(bowler)              AS bowler,      /*the same bowler for all balls in the over*/
            SUM(runs)                AS total_runs
    FROM    ball_data
    GROUP BY match_id, innings_no, over_id
),
max_over_per_match AS (
    /*Keep only those overs which are the ‑highest- conceding ones of their match*/
    SELECT  o.*
    FROM    over_runs o
    JOIN   (SELECT match_id,
                   MAX(total_runs) AS max_runs
            FROM   over_runs
            GROUP  BY match_id) m
      ON  m.match_id = o.match_id
     AND  m.max_runs = o.total_runs
),
best_per_bowler AS (
    /*For every bowler keep his single worst (highest-runs) over among the above set*/
    SELECT  bowler,
            match_id,
            total_runs
    FROM   (SELECT mo.*,
                   ROW_NUMBER() OVER (PARTITION BY bowler
                                      ORDER BY total_runs DESC, match_id) AS rn
            FROM   max_over_per_match mo)
    WHERE  rn = 1
),
top3 AS (
    /*Pick the global top-3 such overs*/
    SELECT *
    FROM   best_per_bowler
    ORDER BY total_runs DESC
    LIMIT 3
)
SELECT  p.player_name  AS bowler_name,
        t.match_id,
        t.total_runs   AS runs_conceded
FROM    top3 t
JOIN    player p
  ON    p.player_id = t.bowler
ORDER BY t.total_runs DESC;