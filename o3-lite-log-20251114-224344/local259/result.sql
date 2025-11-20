WITH
/* 1.  Most–frequent role of every player */
role_cnt AS (
    SELECT player_id ,
           role ,
           COUNT(*) AS cnt
    FROM player_match
    GROUP BY player_id , role
),
most_role AS (
    SELECT player_id ,
           role
    FROM (
        SELECT player_id ,
               role ,
               cnt ,
               ROW_NUMBER() OVER (PARTITION BY player_id
                                  ORDER BY cnt DESC , role) AS rn
        FROM role_cnt
    )
    WHERE rn = 1
),

/* 2.  Matches played by every player */
matches_played AS (
    SELECT player_id ,
           COUNT(DISTINCT match_id) AS matches_played
    FROM player_match
    GROUP BY player_id
),

/* 3.  Every legal delivery faced by a batsman (ignore extras table)  */
batting_delivery AS (
    SELECT bb.striker              AS player_id ,
           bs.match_id ,
           bs.runs_scored
    FROM batsman_scored bs
    JOIN ball_by_ball  bb
         ON  bb.match_id   = bs.match_id
         AND bb.over_id    = bs.over_id
         AND bb.ball_id    = bs.ball_id
         AND bb.innings_no = bs.innings_no
),

/* 4.  Aggregate batting numbers (career) */
batting_tot AS (
    SELECT player_id ,
           SUM(runs_scored)                AS total_runs ,
           COUNT(*)                        AS balls_faced
    FROM batting_delivery
    GROUP BY player_id
),

/* 5.  Runs scored by every player in every match (for 30/50/100 counts, HS) */
batting_per_match AS (
    SELECT player_id ,
           match_id ,
           SUM(runs_scored) AS runs_in_match
    FROM batting_delivery
    GROUP BY player_id , match_id
),
batting_extra AS (
    SELECT player_id ,
           MAX(runs_in_match)                                                  AS highest_score ,
           SUM(CASE WHEN runs_in_match >= 30  THEN 1 ELSE 0 END)               AS matches_30_plus ,
           SUM(CASE WHEN runs_in_match >= 50  THEN 1 ELSE 0 END)               AS matches_50_plus ,
           SUM(CASE WHEN runs_in_match >= 100 THEN 1 ELSE 0 END)               AS matches_100_plus
    FROM batting_per_match
    GROUP BY player_id
),

/* 6.  Dismissals suffered by each player */
dismissals AS (
    SELECT player_out AS player_id ,
           COUNT(*)   AS dismissals
    FROM wicket_taken
    GROUP BY player_out
),

/* 7.  Deliveries bowled by every player, with runs conceded (only batsman runs) */
bowling_delivery AS (
    SELECT bb.bowler                           AS player_id ,
           bb.match_id                         AS match_id ,
           COUNT(*)                            AS balls_bowled ,
           SUM(COALESCE(bs.runs_scored , 0))   AS runs_conceded
    FROM ball_by_ball bb
    LEFT JOIN batsman_scored bs
           ON  bs.match_id   = bb.match_id
           AND bs.over_id    = bb.over_id
           AND bs.ball_id    = bb.ball_id
           AND bs.innings_no = bb.innings_no
    GROUP BY bb.bowler , bb.match_id
),

/* 8.  Career–level bowling aggregates */
bowling_tot AS (
    SELECT player_id ,
           SUM(balls_bowled)                  AS balls_bowled ,
           SUM(runs_conceded)                 AS total_runs_conceded
    FROM bowling_delivery
    GROUP BY player_id
),

/* 9.  Wickets taken by every bowler */
wickets_taken AS (
    SELECT bb.bowler AS player_id ,
           COUNT(*)  AS wickets_taken
    FROM wicket_taken w
    JOIN ball_by_ball bb
         ON  bb.match_id   = w.match_id
         AND bb.over_id    = w.over_id
         AND bb.ball_id    = w.ball_id
         AND bb.innings_no = w.innings_no
    GROUP BY bb.bowler
),

/* 10.  Best bowling figure of every bowler (wickets-runs, choose most wkts then least runs) */
bowling_match_figs AS (
    SELECT bd.player_id ,
           bd.match_id ,
           COALESCE(wt.wkts , 0) AS wickets ,
           bd.runs_conceded
    FROM bowling_delivery bd
    LEFT JOIN (
        SELECT bb.bowler AS player_id ,
               w.match_id ,
               COUNT(*)   AS wkts
        FROM wicket_taken w
        JOIN ball_by_ball bb
             ON  bb.match_id   = w.match_id
             AND bb.over_id    = w.over_id
             AND bb.ball_id    = w.ball_id
             AND bb.innings_no = w.innings_no
        GROUP BY bb.bowler , w.match_id
    ) wt
    ON  wt.player_id = bd.player_id
    AND wt.match_id  = bd.match_id
),
best_bowling AS (
    SELECT player_id ,
           wickets ,
           runs_conceded
    FROM (
        SELECT player_id ,
               wickets ,
               runs_conceded ,
               ROW_NUMBER() OVER (PARTITION BY player_id
                                  ORDER BY wickets DESC , runs_conceded ASC) AS rn
        FROM bowling_match_figs
    )
    WHERE rn = 1
)

/* ====================================================================== */
/* 11.  Final result combining everything                                 */
SELECT  p.player_id                                           AS player_id ,
        p.player_name                                         AS player_name ,
        COALESCE(mr.role , 'Unknown')                         AS most_frequent_role ,
        p.batting_hand                                        AS batting_hand ,
        p.bowling_skill                                       AS bowling_skill ,

        /* Batting totals */
        COALESCE(bt.total_runs , 0)                           AS total_runs ,
        COALESCE(mp.matches_played , 0)                       AS total_matches_played ,
        COALESCE(ds.dismissals , 0)                           AS total_dismissals ,
        CASE WHEN COALESCE(ds.dismissals , 0) = 0
             THEN NULL
             ELSE ROUND(1.0 * bt.total_runs / ds.dismissals , 4)
        END                                                   AS batting_average ,
        COALESCE(be.highest_score , 0)                        AS highest_score ,
        COALESCE(be.matches_30_plus , 0)                      AS matches_30_plus ,
        COALESCE(be.matches_50_plus , 0)                      AS matches_50_plus ,
        COALESCE(be.matches_100_plus , 0)                     AS matches_100_plus ,
        COALESCE(bt.balls_faced , 0)                          AS balls_faced ,
        CASE WHEN COALESCE(bt.balls_faced , 0) = 0
             THEN NULL
             ELSE ROUND(100.0 * bt.total_runs / bt.balls_faced , 4)
        END                                                   AS strike_rate ,

        /* Bowling totals */
        COALESCE(wk.wickets_taken , 0)                        AS total_wickets ,
        CASE WHEN COALESCE(bow.balls_bowled , 0) = 0
             THEN NULL
             ELSE ROUND(6.0 * bow.total_runs_conceded / bow.balls_bowled , 4)
        END                                                   AS economy_rate ,
        CASE WHEN bb.wickets IS NULL
             THEN NULL
             ELSE (bb.wickets || '-' || bb.runs_conceded)
        END                                                   AS best_bowling_figures
FROM      player            p
LEFT JOIN most_role         mr   ON mr.player_id = p.player_id
LEFT JOIN matches_played    mp   ON mp.player_id = p.player_id
LEFT JOIN batting_tot       bt   ON bt.player_id = p.player_id
LEFT JOIN batting_extra     be   ON be.player_id = p.player_id
LEFT JOIN dismissals        ds   ON ds.player_id = p.player_id
LEFT JOIN wickets_taken     wk   ON wk.player_id = p.player_id
LEFT JOIN bowling_tot       bow  ON bow.player_id = p.player_id
LEFT JOIN best_bowling      bb   ON bb.player_id = p.player_id

ORDER BY p.player_id;