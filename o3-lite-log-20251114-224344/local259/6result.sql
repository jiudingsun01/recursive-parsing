WITH
-- 1. Most frequent role of every player
role_count AS (
    SELECT player_id,
           role,
           COUNT(*) AS freq
    FROM player_match
    GROUP BY player_id, role
),
most_role AS (
    SELECT player_id,
           role
    FROM (
        SELECT player_id,
               role,
               freq,
               ROW_NUMBER() OVER (PARTITION BY player_id
                                  ORDER BY freq DESC, role) AS rn
        FROM role_count
    )
    WHERE rn = 1
),

-- 2. Batting statistics per match
batting_per_match AS (
    SELECT bb.striker                    AS player_id,
           bb.match_id,
           SUM(bs.runs_scored)           AS runs,
           COUNT(*)                      AS balls
    FROM ball_by_ball   bb
    JOIN batsman_scored bs
         ON  bb.match_id   = bs.match_id
         AND bb.over_id    = bs.over_id
         AND bb.ball_id    = bs.ball_id
         AND bb.innings_no = bs.innings_no
    GROUP BY bb.striker, bb.match_id
),

-- 3. Batting career aggregates
batting_total AS (
    SELECT player_id,
           SUM(runs)                                           AS total_runs,
           SUM(balls)                                          AS total_balls,
           MAX(runs)                                           AS highest_score,
           SUM(CASE WHEN runs >= 30  THEN 1 ELSE 0 END)        AS matches_30,
           SUM(CASE WHEN runs >= 50  THEN 1 ELSE 0 END)        AS matches_50,
           SUM(CASE WHEN runs >= 100 THEN 1 ELSE 0 END)        AS matches_100
    FROM batting_per_match
    GROUP BY player_id
),

-- 4. Matches played
matches_played AS (
    SELECT player_id,
           COUNT(DISTINCT match_id) AS matches_played
    FROM player_match
    GROUP BY player_id
),

-- 5. Dismissals
dismissals AS (
    SELECT player_out AS player_id,
           COUNT(*)   AS dismissals
    FROM wicket_taken
    GROUP BY player_out
),

-- 6. Bowling statistics per match
bowling_per_match AS (
    SELECT bb.bowler                   AS player_id,
           bb.match_id,
           SUM(COALESCE(bs.runs_scored,0))                         AS runs_conceded,
           SUM(CASE WHEN wt.player_out IS NOT NULL THEN 1 ELSE 0 END) AS wickets,
           COUNT(*)                                                 AS balls
    FROM ball_by_ball bb
    LEFT JOIN batsman_scored bs
           ON  bb.match_id   = bs.match_id
           AND bb.over_id    = bs.over_id
           AND bb.ball_id    = bs.ball_id
           AND bb.innings_no = bs.innings_no
    LEFT JOIN wicket_taken wt
           ON  bb.match_id   = wt.match_id
           AND bb.over_id    = wt.over_id
           AND bb.ball_id    = wt.ball_id
           AND bb.innings_no = wt.innings_no
    GROUP BY bb.bowler, bb.match_id
),

-- 7. Bowling career aggregates
bowling_total AS (
    SELECT player_id,
           SUM(wickets)       AS total_wickets,
           SUM(runs_conceded) AS total_runs_conceded,
           SUM(balls)         AS total_balls_bowled
    FROM bowling_per_match
    GROUP BY player_id
),

-- 8. Best bowling in a single match
best_bowling AS (
    SELECT player_id,
           printf('%d-%d', wickets, runs_conceded) AS best_figures
    FROM (
        SELECT player_id,
               wickets,
               runs_conceded,
               ROW_NUMBER() OVER (PARTITION BY player_id
                                  ORDER BY wickets DESC, runs_conceded ASC) AS rn
        FROM bowling_per_match
    )
    WHERE rn = 1
)

-- 9. Final result
SELECT
    p.player_id,
    p.player_name,
    mr.role                                      AS most_frequent_role,
    p.batting_hand,
    p.bowling_skill,

    COALESCE(bt.total_runs,0)                    AS total_runs,
    COALESCE(mp.matches_played,0)                AS total_matches,
    COALESCE(ds.dismissals,0)                    AS total_dismissals,
    CASE WHEN COALESCE(ds.dismissals,0) > 0
         THEN ROUND(bt.total_runs * 1.0 / ds.dismissals,4)
         ELSE NULL
    END                                          AS batting_average,
    COALESCE(bt.highest_score,0)                 AS highest_score,
    COALESCE(bt.matches_30,0)                    AS matches_30_plus,
    COALESCE(bt.matches_50,0)                    AS matches_50_plus,
    COALESCE(bt.matches_100,0)                   AS matches_100_plus,
    COALESCE(bt.total_balls,0)                   AS balls_faced,
    CASE WHEN COALESCE(bt.total_balls,0) > 0
         THEN ROUND(bt.total_runs * 100.0 / bt.total_balls,4)
         ELSE NULL
    END                                          AS strike_rate,

    COALESCE(bw.total_wickets,0)                 AS total_wickets,
    CASE WHEN COALESCE(bw.total_balls_bowled,0) > 0
         THEN ROUND(bw.total_runs_conceded * 6.0 / bw.total_balls_bowled,4)
         ELSE NULL
    END                                          AS economy_rate,
    COALESCE(bb.best_figures,'0-0')              AS best_bowling
FROM player p
LEFT JOIN most_role     mr ON p.player_id = mr.player_id
LEFT JOIN batting_total bt ON p.player_id = bt.player_id
LEFT JOIN matches_played mp ON p.player_id = mp.player_id
LEFT JOIN dismissals    ds ON p.player_id = ds.player_id
LEFT JOIN bowling_total bw ON p.player_id = bw.player_id
LEFT JOIN best_bowling  bb ON p.player_id = bb.player_id;