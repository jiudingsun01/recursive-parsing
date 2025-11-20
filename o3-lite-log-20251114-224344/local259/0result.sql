WITH roles AS (
    SELECT 
        player_id,
        role,
        COUNT(*)                                  AS role_cnt,
        ROW_NUMBER() OVER (PARTITION BY player_id 
                           ORDER BY COUNT(*) DESC, role) AS rn
    FROM player_match
    GROUP BY player_id, role
),
preferred_role AS (
    SELECT player_id,
           role AS most_frequent_role
    FROM roles
    WHERE rn = 1
),

/* -------------  BATSMAN SIDE ------------- */
batsman_deliveries AS (
    SELECT 
        bb.match_id,
        bb.striker                AS player_id,
        bs.runs_scored
    FROM ball_by_ball   bb
    JOIN batsman_scored bs
      ON bb.match_id   = bs.match_id
     AND bb.over_id    = bs.over_id
     AND bb.ball_id    = bs.ball_id
     AND bb.innings_no = bs.innings_no
),
batting_totals AS (
    SELECT 
        player_id,
        SUM(runs_scored)                       AS total_runs,
        COUNT(*)                               AS balls_faced
    FROM batsman_deliveries
    GROUP BY player_id
),
batting_per_match AS (
    SELECT 
        match_id,
        player_id,
        SUM(runs_scored)                       AS runs_in_match
    FROM batsman_deliveries
    GROUP BY match_id, player_id
),
batting_match_stats AS (
    SELECT 
        player_id,
        MAX(runs_in_match)                                           AS highest_score,
        SUM(CASE WHEN runs_in_match >=  30 THEN 1 ELSE 0 END)        AS matches_30plus,
        SUM(CASE WHEN runs_in_match >=  50 THEN 1 ELSE 0 END)        AS matches_50plus,
        SUM(CASE WHEN runs_in_match >= 100 THEN 1 ELSE 0 END)        AS matches_100plus
    FROM batting_per_match
    GROUP BY player_id
),
dismissals AS (
    SELECT 
        player_out                        AS player_id,
        COUNT(*)                          AS dismissals
    FROM wicket_taken
    GROUP BY player_out
),
player_matches AS (
    SELECT 
        player_id,
        COUNT(DISTINCT match_id)          AS matches_played
    FROM player_match
    GROUP BY player_id
),

/* -------------  BOWLER SIDE ------------- */
bowler_runs_balls AS (
    SELECT 
        bb.match_id,
        bb.bowler              AS player_id,
        SUM(bs.runs_scored)    AS runs_conceded,
        COUNT(*)               AS balls_bowled
    FROM ball_by_ball   bb
    JOIN batsman_scored bs
      ON bb.match_id   = bs.match_id
     AND bb.over_id    = bs.over_id
     AND bb.ball_id    = bs.ball_id
     AND bb.innings_no = bs.innings_no
    GROUP BY bb.match_id, bb.bowler
),
wickets_per_match AS (
    SELECT 
        bb.match_id,
        bb.bowler              AS player_id,
        COUNT(*)               AS wickets
    FROM wicket_taken wt
    JOIN ball_by_ball bb
      ON wt.match_id   = bb.match_id
     AND wt.over_id    = bb.over_id
     AND wt.ball_id    = bb.ball_id
     AND wt.innings_no = bb.innings_no
    GROUP BY bb.match_id, bb.bowler
),
bowling_per_match AS (
    SELECT 
        brb.player_id,
        brb.match_id,
        COALESCE(wpm.wickets,0)  AS wickets,
        brb.runs_conceded,
        brb.balls_bowled
    FROM bowler_runs_balls brb
    LEFT JOIN wickets_per_match wpm
      ON brb.player_id = wpm.player_id
     AND brb.match_id  = wpm.match_id
),
bowling_totals AS (
    SELECT 
        player_id,
        SUM(wickets)            AS total_wickets,
        SUM(runs_conceded)      AS total_runs_conceded,
        SUM(balls_bowled)       AS total_balls_bowled
    FROM bowling_per_match
    GROUP BY player_id
),
best_bowling_ranked AS (
    SELECT 
        player_id,
        wickets,
        runs_conceded,
        ROW_NUMBER() OVER (PARTITION BY player_id 
                           ORDER BY wickets DESC, runs_conceded ASC) AS rn
    FROM bowling_per_match
),
best_bowling AS (
    SELECT 
        player_id,
        printf('%d-%d', wickets, runs_conceded) AS best_bowling
    FROM best_bowling_ranked
    WHERE rn = 1
)

/* -------------  FINAL OUTPUT ------------- */
SELECT
    p.player_id,
    p.player_name,
    pr.most_frequent_role,
    p.batting_hand,
    p.bowling_skill,

    COALESCE(bt.total_runs, 0)                                 AS total_runs_scored,
    COALESCE(pm.matches_played, 0)                             AS total_matches_played,
    COALESCE(d.dismissals, 0)                                  AS total_times_dismissed,
    CASE WHEN COALESCE(d.dismissals,0) > 0 
         THEN ROUND(bt.total_runs * 1.0 / d.dismissals, 4) 
         ELSE NULL END                                         AS batting_average,

    COALESCE(bms.highest_score, 0)                             AS highest_score,
    COALESCE(bms.matches_30plus, 0)                            AS matches_with_30_plus,
    COALESCE(bms.matches_50plus, 0)                            AS matches_with_50_plus,
    COALESCE(bms.matches_100plus, 0)                           AS matches_with_100_plus,

    COALESCE(bt.balls_faced, 0)                                AS total_balls_faced,
    CASE WHEN COALESCE(bt.balls_faced,0) > 0 
         THEN ROUND(bt.total_runs * 100.0 / bt.balls_faced, 4) 
         ELSE NULL END                                         AS strike_rate,

    COALESCE(bwt.total_wickets, 0)                             AS total_wickets_taken,
    CASE WHEN COALESCE(bwt.total_balls_bowled,0) > 0 
         THEN ROUND(bwt.total_runs_conceded * 6.0 / bwt.total_balls_bowled, 4) 
         ELSE NULL END                                         AS economy_rate,

    bb.best_bowling
FROM player p
LEFT JOIN preferred_role      pr  ON p.player_id = pr.player_id
LEFT JOIN batting_totals      bt  ON p.player_id = bt.player_id
LEFT JOIN batting_match_stats bms ON p.player_id = bms.player_id
LEFT JOIN player_matches      pm  ON p.player_id = pm.player_id
LEFT JOIN dismissals          d   ON p.player_id = d.player_id
LEFT JOIN bowling_totals      bwt ON p.player_id = bwt.player_id
LEFT JOIN best_bowling        bb  ON p.player_id = bb.player_id
ORDER BY p.player_id;