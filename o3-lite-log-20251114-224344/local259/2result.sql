WITH 
/* 1.  Most–frequent role for every player */
role_counts AS (
    SELECT player_id,
           role,
           COUNT(*) AS cnt
    FROM player_match
    GROUP BY player_id, role
),
roles AS (
    SELECT player_id,
           role
    FROM (
        SELECT player_id,
               role,
               ROW_NUMBER() OVER (PARTITION BY player_id ORDER BY cnt DESC) AS rn
        FROM role_counts
    )
    WHERE rn = 1
),

/* 2.  How many matches each player appeared in */
matches_played AS (
    SELECT player_id,
           COUNT(DISTINCT match_id) AS matches_played
    FROM player_match
    GROUP BY player_id
),

/* 3.  Batting – runs & balls per (player,match) */
batting_match AS (
    SELECT   b.striker                         AS player_id,
             b.match_id,
             SUM(bs.runs_scored)               AS runs_in_match,
             COUNT(*)                          AS balls_faced_in_match
    FROM     ball_by_ball      AS b
    JOIN     batsman_scored    AS bs
           ON bs.match_id   = b.match_id
          AND bs.over_id    = b.over_id
          AND bs.ball_id    = b.ball_id
          AND bs.innings_no = b.innings_no
    GROUP BY b.striker,
             b.match_id
),

/* 4.  Batting – aggregate career figures */
batting_totals AS (
    SELECT player_id,
           SUM(runs_in_match)                                    AS total_runs,
           SUM(balls_faced_in_match)                             AS balls_faced,
           MAX(runs_in_match)                                    AS highest_score,
           SUM(CASE WHEN runs_in_match >= 30  THEN 1 ELSE 0 END) AS matches_30,
           SUM(CASE WHEN runs_in_match >= 50  THEN 1 ELSE 0 END) AS matches_50,
           SUM(CASE WHEN runs_in_match >= 100 THEN 1 ELSE 0 END) AS matches_100
    FROM   batting_match
    GROUP BY player_id
),

/* 5.  Dismissals (times out) */
dismissals AS (
    SELECT player_out AS player_id,
           COUNT(*)   AS dismissals
    FROM   wicket_taken
    GROUP BY player_out
),

/* 6.  Bowling – figures per (player,match) */
bowling_match AS (
    SELECT b.bowler                               AS player_id,
           b.match_id,
           SUM(COALESCE(bs.runs_scored,0))        AS runs_conceded,
           COUNT(*)                               AS balls_bowled,
           SUM(CASE WHEN wt.player_out IS NOT NULL THEN 1 ELSE 0 END) AS wickets_taken
    FROM   ball_by_ball AS b
    LEFT JOIN batsman_scored AS bs
           ON bs.match_id   = b.match_id
          AND bs.over_id    = b.over_id
          AND bs.ball_id    = b.ball_id
          AND bs.innings_no = b.innings_no
    LEFT JOIN wicket_taken  AS wt
           ON wt.match_id   = b.match_id
          AND wt.over_id    = b.over_id
          AND wt.ball_id    = b.ball_id
          AND wt.innings_no = b.innings_no
    GROUP BY b.bowler,
             b.match_id
),

/* 7.  Bowling – aggregate career figures */
bowling_totals AS (
    SELECT player_id,
           SUM(wickets_taken) AS total_wickets,
           SUM(runs_conceded) AS runs_conceded,
           SUM(balls_bowled)  AS balls_bowled
    FROM   bowling_match
    GROUP BY player_id
),

/* 8.  Best bowling in a match (max wickets, tie-break on least runs) */
best_bowling AS (
    SELECT player_id,
           printf('%d-%d', wickets_taken, runs_conceded) AS best_bowling_figures
    FROM (
        SELECT player_id,
               wickets_taken,
               runs_conceded,
               ROW_NUMBER() OVER (PARTITION BY player_id 
                                  ORDER BY wickets_taken DESC, runs_conceded ASC) AS rn
        FROM bowling_match
    )
    WHERE rn = 1
)

/* 9.  Final result */
SELECT  p.player_id,
        p.player_name,
        COALESCE(r.role, '')                       AS most_frequent_role,
        p.batting_hand,
        p.bowling_skill,
        COALESCE(bt.total_runs, 0)                 AS total_runs,
        COALESCE(mp.matches_played, 0)             AS total_matches_played,
        COALESCE(d.dismissals, 0)                  AS total_dismissals,
        ROUND(
            COALESCE(bt.total_runs,0) / NULLIF(d.dismissals,0),
            4
        )                                          AS batting_average,
        COALESCE(bt.highest_score, 0)              AS highest_score,
        COALESCE(bt.matches_30, 0)                 AS matches_30_plus,
        COALESCE(bt.matches_50, 0)                 AS matches_50_plus,
        COALESCE(bt.matches_100,0)                 AS matches_100_plus,
        COALESCE(bt.balls_faced, 0)                AS total_balls_faced,
        ROUND(
            COALESCE(bt.total_runs,0) * 100.0 / NULLIF(bt.balls_faced,0),
            4
        )                                          AS strike_rate,
        COALESCE(bwt.total_wickets, 0)             AS total_wickets_taken,
        ROUND(
            COALESCE(bwt.runs_conceded,0) * 6.0 / NULLIF(bwt.balls_bowled,0),
            4
        )                                          AS economy_rate,
        COALESCE(bb.best_bowling_figures, '0-0')   AS best_bowling_performance
FROM    player               AS p
LEFT JOIN roles              AS r   ON r.player_id  = p.player_id
LEFT JOIN batting_totals     AS bt  ON bt.player_id = p.player_id
LEFT JOIN matches_played     AS mp  ON mp.player_id = p.player_id
LEFT JOIN dismissals         AS d   ON d.player_id  = p.player_id
LEFT JOIN bowling_totals     AS bwt ON bwt.player_id= p.player_id
LEFT JOIN best_bowling       AS bb  ON bb.player_id = p.player_id
ORDER BY p.player_id;