WITH 

/* 1. Most–frequent role of every player */
most_role AS (
    SELECT player_id ,
           role AS most_role
    FROM (
        SELECT player_id ,
               role ,
               COUNT(*)                                       AS cnt ,
               ROW_NUMBER() OVER (PARTITION BY player_id
                                   ORDER BY COUNT(*) DESC , role) AS rn
        FROM player_match
        GROUP BY player_id , role
    )
    WHERE rn = 1
),

/* 2. Matches played by every player */
matches_played AS (
    SELECT player_id ,
           COUNT (DISTINCT match_id) AS matches_played
    FROM   player_match
    GROUP  BY player_id
),

/* 3. Batting – runs & balls faced in every match */
batting_per_match AS (
    SELECT bb.striker                    AS player_id ,
           bb.match_id ,
           COUNT(*)                      AS balls_faced ,
           SUM(bs.runs_scored)           AS runs_in_match
    FROM   ball_by_ball  bb
           JOIN batsman_scored bs
                ON  bs.match_id   = bb.match_id
                AND bs.over_id    = bb.over_id
                AND bs.ball_id    = bb.ball_id
                AND bs.innings_no = bb.innings_no
    GROUP  BY bb.striker , bb.match_id
),

/* 4. Batting – career aggregates */
batting_totals AS (
    SELECT player_id ,
           SUM(runs_in_match)                                  AS total_runs ,
           SUM(balls_faced)                                    AS total_balls ,
           MAX(runs_in_match)                                  AS highest_score ,
           SUM(CASE WHEN runs_in_match >=  30 THEN 1 ELSE 0 END) AS matches_30 ,
           SUM(CASE WHEN runs_in_match >=  50 THEN 1 ELSE 0 END) AS matches_50 ,
           SUM(CASE WHEN runs_in_match >= 100 THEN 1 ELSE 0 END) AS matches_100
    FROM   batting_per_match
    GROUP  BY player_id
),

/* 5. Dismissals of every player */
dismissals AS (
    SELECT player_out               AS player_id ,
           COUNT(*)                 AS times_out
    FROM   wicket_taken
    GROUP  BY player_out
),

/* 6. Bowling – per-match figures */
bowling_per_match AS (
    SELECT bb.bowler                        AS player_id ,
           bb.match_id ,
           COUNT(*)                         AS balls_bowled ,
           COALESCE(SUM(bs.runs_scored),0)  AS runs_conceded ,
           COALESCE(SUM(CASE WHEN w.player_out IS NOT NULL THEN 1 END),0) AS wickets
    FROM   ball_by_ball bb
           LEFT JOIN batsman_scored bs
                  ON  bs.match_id   = bb.match_id
                  AND bs.over_id    = bb.over_id
                  AND bs.ball_id    = bb.ball_id
                  AND bs.innings_no = bb.innings_no
           LEFT JOIN wicket_taken w
                  ON  w.match_id    = bb.match_id
                  AND w.over_id     = bb.over_id
                  AND w.ball_id     = bb.ball_id
                  AND w.innings_no  = bb.innings_no
    GROUP  BY bb.bowler , bb.match_id
),

/* 7. Bowling – career aggregates */
bowling_totals AS (
    SELECT player_id ,
           SUM(balls_bowled)                        AS total_balls_bowled ,
           SUM(runs_conceded)                       AS runs_conceded ,
           CASE WHEN SUM(balls_bowled)=0
                THEN NULL
                ELSE (SUM(runs_conceded)*6.0)/SUM(balls_bowled)
           END                                      AS economy_rate
    FROM   bowling_per_match
    GROUP  BY player_id
),

wickets_totals AS (
    SELECT player_id ,
           SUM(wickets) AS wickets_taken
    FROM   bowling_per_match
    GROUP  BY player_id
),

/* 8. Best bowling in a match (most wkts, if tie least runs) */
best_bowling AS (
    SELECT player_id ,
           CAST(wickets AS TEXT)||'-'||CAST(runs_conceded AS TEXT) AS best_bowling
    FROM (
        SELECT player_id ,
               wickets ,
               runs_conceded ,
               ROW_NUMBER() OVER (PARTITION BY player_id
                                   ORDER BY wickets DESC , runs_conceded ASC) AS rn
        FROM   bowling_per_match
    )
    WHERE rn = 1
)

/* 9. Final output */
SELECT p.player_id ,
       p.player_name ,
       COALESCE(mr.most_role,'')                         AS most_frequent_role ,
       p.batting_hand ,
       p.bowling_skill ,
       COALESCE(bt.total_runs,0)                         AS total_runs ,
       COALESCE(mp.matches_played,0)                     AS total_matches ,
       COALESCE(d.times_out,0)                           AS total_dismissals ,
       CASE WHEN COALESCE(d.times_out,0)=0
            THEN NULL
            ELSE ROUND(bt.total_runs*1.0/d.times_out,4)
       END                                               AS batting_average ,
       COALESCE(bt.highest_score,0)                      AS highest_score ,
       COALESCE(bt.matches_30,0)                         AS matches_30_plus ,
       COALESCE(bt.matches_50,0)                         AS matches_50_plus ,
       COALESCE(bt.matches_100,0)                        AS matches_100_plus ,
       COALESCE(bt.total_balls,0)                        AS balls_faced ,
       CASE WHEN COALESCE(bt.total_balls,0)=0
            THEN NULL
            ELSE ROUND(bt.total_runs*100.0/bt.total_balls,4)
       END                                               AS strike_rate ,
       COALESCE(wk.wickets_taken,0)                      AS wickets_taken ,
       ROUND(COALESCE(btot.economy_rate,0),4)            AS economy_rate ,
       COALESCE(bb.best_bowling,'-')                     AS best_bowling
FROM   player p
       LEFT JOIN most_role      mr   ON p.player_id = mr.player_id
       LEFT JOIN matches_played mp   ON p.player_id = mp.player_id
       LEFT JOIN batting_totals bt   ON p.player_id = bt.player_id
       LEFT JOIN dismissals     d    ON p.player_id = d.player_id
       LEFT JOIN wickets_totals wk   ON p.player_id = wk.player_id
       LEFT JOIN bowling_totals btot ON p.player_id = btot.player_id
       LEFT JOIN best_bowling   bb   ON p.player_id = bb.player_id
ORDER BY p.player_id;