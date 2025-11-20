/*---------------------------------------------------------------
  1.  legal_balls       : all legitimate deliveries ( no wides /
                          no-balls ) with runs scored off the bat
  2.  bowler_runs_balls : total legal balls & runs conceded
                          ( only off the bat ) for every bowler
  3.  bowler_wkts       : total wickets credited to every bowler
                          ( run-outs & other non-bowler dismissals
                          are excluded )
  4.  bowler_match_perf : per-match runs / wickets for every bowler
                          – used to find the “best figures”
  5.  best_perf         : best figures ( most wickets, then least
                          runs ) expressed as  “wickets-runs”
  6.  final_stats       : required output – total wickets, economy
                          rate, strike rate and best figures
----------------------------------------------------------------*/
WITH legal_balls AS (               -- every legal delivery
    SELECT  b.match_id,
            b.over_id,
            b.ball_id,
            b.innings_no,
            b.bowler                       AS player_id,
            COALESCE(bs.runs_scored,0)     AS bat_runs
    FROM    ball_by_ball  b
    LEFT JOIN batsman_scored  bs
           ON  bs.match_id   = b.match_id
          AND  bs.over_id    = b.over_id
          AND  bs.ball_id    = b.ball_id
          AND  bs.innings_no = b.innings_no
    LEFT JOIN extra_runs      er
           ON  er.match_id    = b.match_id
          AND  er.over_id     = b.over_id
          AND  er.ball_id     = b.ball_id
          AND  er.innings_no  = b.innings_no
    /* keep the ball only if it is NOT a wide or no-ball           */
    WHERE   er.extra_type IS NULL
        OR  er.extra_type NOT IN ('wides','noballs','no ball','wide')
),
/* total legal balls delivered & runs conceded (off the bat) */
bowler_runs_balls AS (
    SELECT  player_id,
            COUNT(*)                    AS legal_balls,
            SUM(bat_runs)               AS runs_conceded
    FROM    legal_balls
    GROUP BY player_id
),
/* all wickets credited to a bowler                               */
bowler_wkts AS (
    SELECT  bb.bowler        AS player_id,
            COUNT(*)         AS wickets
    FROM    wicket_taken  w
    JOIN    ball_by_ball  bb
           ON  bb.match_id   = w.match_id
          AND  bb.over_id    = w.over_id
          AND  bb.ball_id    = w.ball_id
          AND  bb.innings_no = w.innings_no
    /* exclude dismissals that do NOT credit the bowler            */
    WHERE   w.kind_out NOT IN ('run out','retired hurt')
    GROUP BY bb.bowler
),
/* per-match figures for “best bowling”                            */
bowler_match_perf AS (
    SELECT  lb.player_id,
            lb.match_id,
            SUM(lb.bat_runs)                                        AS runs_conceded,
            SUM( CASE
                    WHEN wt.kind_out NOT IN ('run out','retired hurt')
                         AND wt.player_out IS NOT NULL THEN 1
                    ELSE 0
                 END )                                              AS wickets
    FROM       legal_balls  lb
    LEFT JOIN  wicket_taken wt
           ON  wt.match_id   = lb.match_id
          AND  wt.over_id    = lb.over_id
          AND  wt.ball_id    = lb.ball_id
          AND  wt.innings_no = lb.innings_no
    GROUP BY lb.player_id , lb.match_id
),
/* choose the match with most wickets ( then least runs )          */
best_perf AS (
    SELECT  player_id,
            printf('%d-%d', wickets, runs_conceded) AS best_figures
    FROM   (
        SELECT  player_id,
                wickets,
                runs_conceded,
                ROW_NUMBER() OVER (PARTITION BY player_id
                                   ORDER BY wickets DESC, runs_conceded ASC) AS rn
        FROM    bowler_match_perf
    )
    WHERE rn = 1
),
/* final assembly                                                  */
final_stats AS (
    SELECT  p.player_id,
            p.player_name,
            COALESCE(bw.wickets,0)                             AS total_wickets,
            ROUND( (brb.runs_conceded * 6.0) / brb.legal_balls , 4)  AS economy_rate,
            ROUND( (brb.legal_balls * 1.0) / bw.wickets , 4 )        AS strike_rate,
            bp.best_figures
    FROM        player              p
    JOIN        bowler_runs_balls   brb  ON brb.player_id = p.player_id
    LEFT JOIN   bowler_wkts         bw   ON bw.player_id  = p.player_id
    LEFT JOIN   best_perf           bp   ON bp.player_id  = p.player_id
)
SELECT  player_name,
        total_wickets,
        economy_rate,
        strike_rate,
        best_figures
FROM    final_stats
WHERE   total_wickets > 0                    -- show only actual bowlers
ORDER BY total_wickets DESC,
         economy_rate ASC;