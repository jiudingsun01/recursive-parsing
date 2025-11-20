WITH
/* ---------------- Most–frequent role ---------------- */
role_counts AS (
    SELECT player_id ,
           role ,
           COUNT(*) AS cnt
    FROM player_match
    GROUP BY player_id , role
),
max_role_cnt AS (
    SELECT player_id ,
           MAX(cnt) AS max_cnt
    FROM role_counts
    GROUP BY player_id
),
player_role AS (
    /* keep the alphabetically–first role when there is a tie */
    SELECT rc.player_id ,
           MIN(rc.role) AS most_frequent_role
    FROM role_counts rc
    JOIN max_role_cnt mc
         ON mc.player_id = rc.player_id
        AND mc.max_cnt   = rc.cnt
    GROUP BY rc.player_id
),

/* ---------------- Matches played ---------------- */
matches_played AS (
    SELECT player_id ,
           COUNT(DISTINCT match_id) AS matches_played
    FROM player_match
    GROUP BY player_id
),

/* ---------------- Batting statistics ---------------- */
batsman_runs_per_match AS (
    /* join batsman_scored with ball_by_ball to know the striker */
    SELECT bb.striker  AS player_id ,
           bb.match_id ,
           SUM(bs.runs_scored)               AS runs_in_match ,
           COUNT(*)                          AS balls_in_match
    FROM batsman_scored bs
    JOIN ball_by_ball  bb
         ON  bb.match_id   = bs.match_id
         AND bb.over_id    = bs.over_id
         AND bb.ball_id    = bs.ball_id
         AND bb.innings_no = bs.innings_no
    GROUP BY bb.striker , bb.match_id
),
batting_agg AS (
    SELECT player_id ,
           SUM(runs_in_match)                                        AS total_runs ,
           SUM(balls_in_match)                                       AS total_balls_faced ,
           MAX(runs_in_match)                                        AS highest_score ,
           SUM(CASE WHEN runs_in_match >= 30  THEN 1 ELSE 0 END)     AS matches_30_plus ,
           SUM(CASE WHEN runs_in_match >= 50  THEN 1 ELSE 0 END)     AS matches_50_plus ,
           SUM(CASE WHEN runs_in_match >= 100 THEN 1 ELSE 0 END)     AS matches_100_plus
    FROM batsman_runs_per_match
    GROUP BY player_id
),

/* ---------------- Dismissals ---------------- */
dismissals AS (
    SELECT player_out AS player_id ,
           COUNT(*)   AS total_dismissals
    FROM wicket_taken
    GROUP BY player_out
),

/* ---------------- Bowling statistics ---------------- */
bowling_per_ball AS (
    /* runs conceded are only the batsman runs; extra runs are ignored */
    SELECT bb.bowler                AS player_id ,
           bb.match_id ,
           COALESCE(bs.runs_scored ,0) AS runs_conceded
    FROM ball_by_ball bb
    LEFT JOIN batsman_scored bs
           ON  bs.match_id   = bb.match_id
           AND bs.over_id    = bb.over_id
           AND bs.ball_id    = bb.ball_id
           AND bs.innings_no = bb.innings_no
    WHERE bb.bowler IS NOT NULL
),
bowling_per_match AS (
    SELECT player_id ,
           match_id ,
           COUNT(*)               AS balls_bowled ,
           SUM(runs_conceded)     AS runs_conceded
    FROM bowling_per_ball
    GROUP BY player_id , match_id
),
wickets_per_match AS (
    SELECT bb.bowler AS player_id ,
           wt.match_id ,
           COUNT(*)   AS wickets_in_match
    FROM wicket_taken wt
    JOIN ball_by_ball bb
         ON  bb.match_id   = wt.match_id
         AND bb.over_id    = wt.over_id
         AND bb.ball_id    = wt.ball_id
         AND bb.innings_no = wt.innings_no
    GROUP BY bb.bowler , wt.match_id
),
bowling_agg AS (
    /* overall bowling numbers */
    SELECT bm.player_id ,
           SUM(bm.balls_bowled)   AS total_balls_bowled ,
           SUM(bm.runs_conceded)  AS total_runs_conceded
    FROM bowling_per_match bm
    GROUP BY bm.player_id
),
total_wickets AS (
    SELECT player_id ,
           SUM(wickets_in_match) AS total_wickets
    FROM wickets_per_match
    GROUP BY player_id
),
/* best bowling: most wickets; if tie take fewest runs conceded */
bowling_performance AS (
    SELECT w.player_id ,
           w.match_id ,
           w.wickets_in_match ,
           bm.runs_conceded
    FROM wickets_per_match w
    JOIN bowling_per_match bm
         ON bm.player_id = w.player_id
        AND bm.match_id  = w.match_id
),
best_bowling AS (
    SELECT bp.player_id ,
           bp.wickets_in_match ,
           bp.runs_conceded
    FROM (
        SELECT bp.* ,
               ROW_NUMBER() OVER (PARTITION BY bp.player_id
                                  ORDER BY bp.wickets_in_match DESC ,
                                           bp.runs_conceded ASC) AS rn
        FROM bowling_performance bp
    ) bp
    WHERE rn = 1
)

/* ---------------- Final output ---------------- */
SELECT  p.player_id                              AS player_id ,
        p.player_name                            AS player_name ,
        COALESCE(pr.most_frequent_role , '')     AS most_frequent_role ,
        p.batting_hand ,
        p.bowling_skill ,
        COALESCE(ba.total_runs ,0)               AS total_runs ,
        COALESCE(mp.matches_played ,0)           AS total_matches_played ,
        COALESCE(d.total_dismissals ,0)          AS total_dismissals ,
        CASE WHEN d.total_dismissals IS NOT NULL AND d.total_dismissals>0
             THEN ROUND(1.0 * ba.total_runs / d.total_dismissals ,4)
             ELSE NULL
        END                                      AS batting_average ,
        COALESCE(ba.highest_score ,0)            AS highest_score ,
        COALESCE(ba.matches_30_plus ,0)          AS matches_30_plus ,
        COALESCE(ba.matches_50_plus ,0)          AS matches_50_plus ,
        COALESCE(ba.matches_100_plus ,0)         AS matches_100_plus ,
        COALESCE(ba.total_balls_faced ,0)        AS total_balls_faced ,
        CASE WHEN ba.total_balls_faced IS NOT NULL AND ba.total_balls_faced>0
             THEN ROUND(100.0 * ba.total_runs / ba.total_balls_faced ,4)
             ELSE NULL
        END                                      AS strike_rate ,
        COALESCE(tw.total_wickets ,0)            AS total_wickets ,
        CASE WHEN ba.total_balls_faced IS NOT NULL AND ba.total_balls_faced>0
             THEN ROUND(1.0*ba.total_runs/ba.total_balls_faced*6 ,4)
             ELSE NULL
        END                                      AS economy_rate ,
        CASE WHEN bb.player_id IS NOT NULL
             THEN CAST(bb.wickets_in_match AS TEXT) || '-' || CAST(bb.runs_conceded AS TEXT)
             ELSE NULL
        END                                      AS best_bowling
FROM   player p
LEFT JOIN player_role       pr ON pr.player_id = p.player_id
LEFT JOIN matches_played    mp ON mp.player_id = p.player_id
LEFT JOIN batting_agg       ba ON ba.player_id = p.player_id
LEFT JOIN dismissals        d  ON d.player_id  = p.player_id
LEFT JOIN total_wickets     tw ON tw.player_id = p.player_id
LEFT JOIN bowling_agg       bo ON bo.player_id = p.player_id
LEFT JOIN best_bowling      bb ON bb.player_id = p.player_id
ORDER BY p.player_id;