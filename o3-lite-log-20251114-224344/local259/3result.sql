/*  Career summary for every player                                                  */
/*  All computations are done only with the tables that contain ball-by-ball data   */
/*  Extra runs are ignored as requested                                              */

WITH

/* 1.  Most frequent role a player performed                                        */
role_count AS (
    SELECT
        player_id,
        role,
        COUNT(*)                          AS cnt,
        ROW_NUMBER() OVER (
            PARTITION BY player_id
            ORDER BY COUNT(*) DESC , role        -- if tie pick alphabetically first
        )                                     AS rn
    FROM player_match
    WHERE role IS NOT NULL
    GROUP BY player_id , role
),
most_frequent_role AS (
    SELECT player_id , role
    FROM   role_count
    WHERE  rn = 1
),

/* 2.  Pure batting information                                                     */
batting_base AS (
    /* join so that every delivery knows the striker and the runs scored            */
    SELECT  bbb.striker               AS player_id,
            bbb.match_id,
            SUM(bs.runs_scored)       AS runs_in_match,        -- runs this match
            COUNT(*)                  AS balls_faced_match     -- balls faced this match
    FROM          batsman_scored  bs
    JOIN          ball_by_ball    bbb
           ON     bs.match_id    = bbb.match_id
          AND     bs.over_id     = bbb.over_id
          AND     bs.ball_id     = bbb.ball_id
          AND     bs.innings_no  = bbb.innings_no
    GROUP BY bbb.striker, bbb.match_id
),

batting_totals AS (
    SELECT
        player_id,
        SUM(runs_in_match)            AS total_runs,
        SUM(balls_faced_match)        AS balls_faced
    FROM   batting_base
    GROUP BY player_id
),

batting_performance AS (
    SELECT
        player_id,
        MAX(runs_in_match)                                            AS highest_score,
        SUM(CASE WHEN runs_in_match >= 30 THEN 1 ELSE 0 END)          AS match_30,
        SUM(CASE WHEN runs_in_match >= 50 THEN 1 ELSE 0 END)          AS match_50,
        SUM(CASE WHEN runs_in_match >= 100 THEN 1 ELSE 0 END)         AS match_100
    FROM   batting_base
    GROUP BY player_id
),

/* 3. Dismissals (times out)                                                        */
dismissals AS (
    SELECT player_out AS player_id ,
           COUNT(*)   AS dismissals
    FROM   wicket_taken
    GROUP BY player_out
),

/* 4. Matches played                                                                */
matches_played AS (
    SELECT player_id, COUNT(DISTINCT match_id) AS matches_played
    FROM   player_match
    GROUP BY player_id
),

/* 5. Bowling: runs conceded & balls bowled                                         */
bowling_base AS (
    /* every legal delivery bowled by a player                                      */
    SELECT  bbb.bowler              AS player_id,
            bbb.match_id,
            SUM(COALESCE(bs.runs_scored,0))      AS runs_conceded_match,
            COUNT(*)                              AS balls_bowled_match
    FROM          ball_by_ball     bbb
    LEFT JOIN     batsman_scored   bs
           ON     bs.match_id    = bbb.match_id
          AND     bs.over_id     = bbb.over_id
          AND     bs.ball_id     = bbb.ball_id
          AND     bs.innings_no  = bbb.innings_no
    GROUP BY bbb.bowler , bbb.match_id
),

bowling_totals AS (
    SELECT
        player_id,
        SUM(runs_conceded_match)   AS runs_conceded,
        SUM(balls_bowled_match)    AS balls_bowled
    FROM   bowling_base
    GROUP BY player_id
),

/* 6. Wickets taken                                                                 */
wickets AS (
    SELECT
        bbb.bowler  AS player_id,
        COUNT(*)    AS total_wkts
    FROM   wicket_taken  wt
    JOIN   ball_by_ball  bbb
           ON  wt.match_id   = bbb.match_id
          AND  wt.over_id    = bbb.over_id
          AND  wt.ball_id    = bbb.ball_id
          AND  wt.innings_no = bbb.innings_no
    GROUP BY bbb.bowler
),

/* 7. Best bowling in a single match (most wickets, tie → fewest runs)              */
best_bowling_ranked AS (
    SELECT
        player_id,
        runs_conceded_match,
        (SELECT COUNT(*)
         FROM   wicket_taken wt
         JOIN   ball_by_ball bb
                ON wt.match_id   = bb.match_id
               AND wt.over_id    = bb.over_id
               AND wt.ball_id    = bb.ball_id
               AND wt.innings_no = bb.innings_no
         WHERE  bb.match_id = bowling_base.match_id
         AND    bb.bowler   = bowling_base.player_id)          AS wkts_in_match,
        ROW_NUMBER() OVER (
            PARTITION BY player_id
            ORDER BY
                  /* most wickets first */
                  (SELECT COUNT(*)
                   FROM   wicket_taken wt
                   JOIN   ball_by_ball bb
                          ON wt.match_id   = bb.match_id
                         AND wt.over_id    = bb.over_id
                         AND wt.ball_id    = bb.ball_id
                         AND wt.innings_no = bb.innings_no
                   WHERE  bb.match_id = bowling_base.match_id
                   AND    bb.bowler   = bowling_base.player_id) DESC,
                  /* if tie, fewer runs conceded better */
                  runs_conceded_match ASC
        ) AS rn
    FROM bowling_base
),
best_bowling AS (
    SELECT
        player_id,
        wkts_in_match || '-' || runs_conceded_match AS best_figures
    FROM   best_bowling_ranked
    WHERE  rn = 1
)

/* ---------------- Final output assembling everything --------------------------- */
SELECT
        p.player_id                                            AS player_id,
        p.player_name                                          AS player_name,
        COALESCE(mfr.role,'Unknown')                           AS most_frequent_role,
        p.batting_hand,
        p.bowling_skill,
        COALESCE(bt.total_runs,0)                              AS total_runs,
        COALESCE(mp.matches_played,0)                          AS total_matches_played,
        COALESCE(d.dismissals,0)                               AS total_dismissals,
        CASE
             WHEN COALESCE(d.dismissals,0) = 0
                  THEN NULL
             ELSE ROUND(1.0 * bt.total_runs / d.dismissals ,4)
        END                                                    AS batting_average,
        COALESCE(bp.highest_score,0)                           AS highest_score,
        COALESCE(bp.match_30 ,0)                               AS matches_30_plus,
        COALESCE(bp.match_50 ,0)                               AS matches_50_plus,
        COALESCE(bp.match_100,0)                               AS matches_100_plus,
        COALESCE(bt.balls_faced,0)                             AS balls_faced,
        CASE
            WHEN COALESCE(bt.balls_faced,0)=0
                 THEN NULL
            ELSE ROUND(100.0 * bt.total_runs / bt.balls_faced ,4)
        END                                                    AS strike_rate,
        COALESCE(w.total_wkts,0)                               AS total_wickets,
        CASE
            WHEN COALESCE(bl.balls_bowled,0)=0
                 THEN NULL
            ELSE ROUND(6.0 * bl.runs_conceded / bl.balls_bowled ,4)
        END                                                    AS economy_rate,
        best.best_figures                                      AS best_bowling
FROM   player              p
LEFT  JOIN most_frequent_role  mfr ON p.player_id = mfr.player_id
LEFT  JOIN batting_totals       bt  ON p.player_id = bt.player_id
LEFT  JOIN batting_performance  bp  ON p.player_id = bp.player_id
LEFT  JOIN dismissals           d   ON p.player_id = d.player_id
LEFT  JOIN matches_played       mp  ON p.player_id = mp.player_id
LEFT  JOIN wickets              w   ON p.player_id = w.player_id
LEFT  JOIN bowling_totals       bl  ON p.player_id = bl.player_id
LEFT  JOIN best_bowling         best ON p.player_id = best.player_id
ORDER BY p.player_id;