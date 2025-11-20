WITH legal_deliveries AS (
    /* every ball a bowler delivers, tagging if it is a legal ball
       (wides / no-balls are NOT legal deliveries) and picking only
       the runs scored off the bat                                  */
    SELECT  bb.match_id,
            bb.innings_no,
            bb.over_id,
            bb.ball_id,
            bb.bowler,
            CASE 
                 WHEN er.extra_type IN ('wides','noballs') THEN 0   -- illegal
                 ELSE 1                                            -- legal
            END                       AS legal_ball,
            COALESCE(bs.runs_scored,0) AS bat_runs
    FROM    ball_by_ball  bb
    LEFT JOIN batsman_scored bs
           ON  bs.match_id   = bb.match_id
           AND bs.innings_no = bb.innings_no
           AND bs.over_id    = bb.over_id
           AND bs.ball_id    = bb.ball_id
    LEFT JOIN extra_runs    er
           ON  er.match_id   = bb.match_id
           AND er.innings_no = bb.innings_no
           AND er.over_id    = bb.over_id
           AND er.ball_id    = bb.ball_id
),
/* aggregate runs conceded off the bat and number of legal balls */
bowler_runs_balls AS (
    SELECT  bowler,
            SUM(bat_runs)                    AS total_runs,
            SUM(legal_ball)                  AS legal_balls
    FROM    legal_deliveries
    GROUP BY bowler
),
/* wickets credited to a bowler (exclude run-outs and other non-bowler dismissals) */
bowler_wkts AS (
    SELECT  bb.bowler,
            COUNT(*) AS total_wkts
    FROM    wicket_taken wt
    JOIN    ball_by_ball bb
           ON  bb.match_id   = wt.match_id
           AND bb.innings_no = wt.innings_no
           AND bb.over_id    = wt.over_id
           AND bb.ball_id    = wt.ball_id
    WHERE   wt.kind_out NOT IN ('run out','retired hurt','obstructing the field')
    GROUP BY bb.bowler
),
/* wickets per bowler per match (for finding best figures) */
match_wkts AS (
    SELECT  bb.bowler,
            wt.match_id,
            COUNT(*) AS wkts_in_match
    FROM    wicket_taken wt
    JOIN    ball_by_ball bb
           ON  bb.match_id   = wt.match_id
           AND bb.innings_no = wt.innings_no
           AND bb.over_id    = wt.over_id
           AND bb.ball_id    = wt.ball_id
    WHERE   wt.kind_out NOT IN ('run out','retired hurt','obstructing the field')
    GROUP BY bb.bowler, wt.match_id
),
/* runs conceded by a bowler in every match (off the bat only) */
match_runs AS (
    SELECT  bowler,
            match_id,
            SUM(bat_runs) AS runs_conceded
    FROM    legal_deliveries
    GROUP BY bowler, match_id
),
/* combine wickets & runs per match and pick the best performance:
     – most wickets,
     – if tie, least runs conceded                                 */
best_performance AS (
    SELECT  mw.bowler,
            mw.wkts_in_match,
            COALESCE(mr.runs_conceded,0) AS runs_conceded,
            ROW_NUMBER() OVER (PARTITION BY mw.bowler
                               ORDER BY mw.wkts_in_match DESC,
                                        COALESCE(mr.runs_conceded,0) ASC) AS rn
    FROM    match_wkts mw
    LEFT JOIN match_runs mr
           ON mr.bowler   = mw.bowler
          AND mr.match_id = mw.match_id
),
best_figures AS (
    SELECT  bowler,
            printf('%d-%d', wkts_in_match, runs_conceded) AS best_bowling
    FROM    best_performance
    WHERE   rn = 1
)
/* final output */
SELECT  p.player_name                         AS bowler_name,
        bw.total_wkts                         AS total_wickets,
        ROUND( (br.total_runs * 6.0) / br.legal_balls , 4) AS economy_rate,
        ROUND( (br.legal_balls * 1.0) / bw.total_wkts , 4) AS strike_rate,
        bf.best_bowling
FROM    bowler_wkts      bw
JOIN    bowler_runs_balls br ON br.bowler = bw.bowler
JOIN    best_figures      bf ON bf.bowler = bw.bowler
JOIN    player             p ON p.player_id = bw.bowler
ORDER BY total_wickets DESC, economy_rate ASC;