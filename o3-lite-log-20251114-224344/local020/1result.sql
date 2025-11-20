WITH run_per_ball AS (
    /* runs conceded by each bowler for every ball */
    SELECT 
        bb.bowler,
        COALESCE(bs.runs_scored ,0)          /* runs off the bat            */
      + COALESCE(
            CASE                                   /* add extras that are charged to the bowler */
                 WHEN er.extra_type NOT IN ('legbyes','byes') 
                 THEN er.extra_runs 
                 ELSE 0 
            END ,0) AS runs_conceded
    FROM ball_by_ball  bb
    LEFT JOIN batsman_scored bs
           ON bs.match_id   = bb.match_id
          AND bs.over_id    = bb.over_id
          AND bs.ball_id    = bb.ball_id
          AND bs.innings_no = bb.innings_no
    LEFT JOIN extra_runs    er
           ON er.match_id   = bb.match_id
          AND er.over_id    = bb.over_id
          AND er.ball_id    = bb.ball_id
          AND er.innings_no = bb.innings_no
),  
runs_per_bowler AS (
    SELECT bowler , SUM(runs_conceded) AS runs_conceded
    FROM   run_per_ball
    GROUP  BY bowler
),  
wickets_per_bowler AS (
    /* wickets credited to the bowler (exclude run-outs etc.) */
    SELECT bb.bowler , COUNT(*) AS wickets
    FROM   wicket_taken wt
    JOIN   ball_by_ball bb
           ON  bb.match_id   = wt.match_id
           AND bb.over_id    = wt.over_id
           AND bb.ball_id    = wt.ball_id
           AND bb.innings_no = wt.innings_no
    WHERE  wt.kind_out NOT IN ('run out','retired hurt','obstructing the field')
    GROUP  BY bb.bowler
),  
bowling_avg AS (
    SELECT 
        r.bowler,
        r.runs_conceded,
        w.wickets,
        CAST(r.runs_conceded AS REAL) / w.wickets AS avg_per_wicket
    FROM   runs_per_bowler    r
    JOIN   wickets_per_bowler w
           ON r.bowler = w.bowler
)
SELECT p.player_name
FROM   bowling_avg ba
JOIN   player p
       ON p.player_id = ba.bowler
ORDER  BY ba.avg_per_wicket ASC
LIMIT 1;