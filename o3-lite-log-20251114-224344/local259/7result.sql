WITH
/* 1.  role that a player appeared in most often */
role_counts AS (
    SELECT
        player_id,
        role,
        COUNT(*) AS cnt
    FROM player_match
    GROUP BY player_id , role
),
most_role AS (
    SELECT player_id ,
           role
    FROM (
        SELECT
            player_id ,
            role ,
            cnt ,
            ROW_NUMBER() OVER (PARTITION BY player_id ORDER BY cnt DESC , role ) AS rn
        FROM role_counts
    )
    WHERE rn = 1
),

/* 2.  how many matches each player appeared in             */
matches_played AS (
    SELECT
        player_id,
        COUNT( DISTINCT match_id)     AS matches_played
    FROM player_match
    GROUP BY player_id
),

/* 3.  batting – runs and balls PER BALL */
balls_and_runs AS (
    SELECT
        bbb.match_id,
        bbb.striker         AS player_id,
        bs.runs_scored      AS runs_scored
    FROM ball_by_ball  AS bbb
    JOIN batsman_scored AS bs
      ON  bs.match_id   = bbb.match_id
      AND bs.over_id    = bbb.over_id
      AND bs.ball_id    = bbb.ball_id
      AND bs.innings_no = bbb.innings_no
),

/* 3a.  batting per match (needed for 30/50/100 & HS) */
batting_per_match AS (
    SELECT
        match_id,
        player_id,
        SUM(runs_scored)            AS runs_scored,
        COUNT(*)                    AS balls_faced
    FROM balls_and_runs
    GROUP BY match_id , player_id
),

/* 3b. career‐wide batting aggregates */
batting_totals AS (
    SELECT
        player_id,
        SUM(runs_scored)                           AS total_runs,
        SUM(balls_faced)                           AS balls_faced,
        MAX(runs_scored)                           AS highest_score,
        SUM( CASE WHEN runs_scored >= 30 THEN 1 ELSE 0 END) AS matches_30plus,
        SUM( CASE WHEN runs_scored >= 50 THEN 1 ELSE 0 END) AS matches_50plus,
        SUM( CASE WHEN runs_scored >= 100 THEN 1 ELSE 0 END) AS matches_100plus
    FROM batting_per_match
    GROUP BY player_id
),

/* 4.  dismissals as a batsman */
dismissals AS (
    SELECT
        player_out AS player_id,
        COUNT(*)   AS dismissals
    FROM wicket_taken
    GROUP BY player_out
),

/* 5.  bowling – runs conceded & wickets PER BALL */
bowling_per_ball AS (
    SELECT
        bbb.match_id,
        bbb.bowler                     AS player_id,
        bs.runs_scored                 AS runs_conceded,
        (CASE WHEN wt.player_out IS NULL THEN 0 ELSE 1 END) AS is_wicket
    FROM ball_by_ball AS bbb
    JOIN batsman_scored AS bs
      ON bs.match_id   = bbb.match_id
     AND bs.over_id    = bbb.over_id
     AND bs.ball_id    = bbb.ball_id
     AND bs.innings_no = bbb.innings_no
    LEFT JOIN wicket_taken AS wt
      ON wt.match_id   = bbb.match_id
     AND wt.over_id    = bbb.over_id
     AND wt.ball_id    = bbb.ball_id
     AND wt.innings_no = bbb.innings_no
),

/* 5a. career‐wide bowling aggregates */
bowling_totals AS (
    SELECT
        player_id,
        SUM(is_wicket)                AS total_wickets,
        SUM(runs_conceded)            AS runs_conceded,
        COUNT(*)                      AS balls_bowled
    FROM bowling_per_ball
    GROUP BY player_id
),

/* 5b. bowling figures per match (to get best bowling) */
bowling_per_match AS (
    SELECT
        match_id,
        player_id,
        SUM(is_wicket)    AS wkts_in_match,
        SUM(runs_conceded) AS runs_in_match
    FROM bowling_per_ball
    GROUP BY match_id , player_id
),

best_bowling AS (
    SELECT
        player_id,
        wkts_in_match,
        runs_in_match,
        wkts_in_match || '-' || runs_in_match AS best_figures
    FROM (
        SELECT
            player_id,
            wkts_in_match,
            runs_in_match,
            ROW_NUMBER() OVER (PARTITION BY player_id
                               ORDER BY wkts_in_match DESC,
                                        runs_in_match ASC) AS rn
        FROM bowling_per_match
    )
    WHERE rn = 1
),

/* 6.   gather everything together */
final_stats AS (
    SELECT
        p.player_id,
        p.player_name,
        COALESCE(mr.role , '')                                    AS most_frequent_role,
        p.batting_hand,
        p.bowling_skill,

        COALESCE(bt.total_runs , 0)                              AS total_runs,
        COALESCE(mp.matches_played , 0)                          AS matches_played,
        COALESCE(d.dismissals , 0)                               AS dismissals,
        CASE 
            WHEN COALESCE(d.dismissals ,0) > 0 
                 THEN ROUND( CAST(bt.total_runs AS REAL) / d.dismissals , 4)
            ELSE NULL
        END                                                       AS batting_average,

        COALESCE(bt.highest_score , 0)                           AS highest_score,
        COALESCE(bt.matches_30plus , 0)                          AS matches_with_30_plus,
        COALESCE(bt.matches_50plus , 0)                          AS matches_with_50_plus,
        COALESCE(bt.matches_100plus, 0)                          AS matches_with_100_plus,

        COALESCE(bt.balls_faced , 0)                             AS balls_faced,
        CASE 
            WHEN COALESCE(bt.balls_faced ,0) > 0
                 THEN ROUND( bt.total_runs * 100.0 / bt.balls_faced , 4)
            ELSE NULL
        END                                                       AS strike_rate,

        COALESCE(bwt.total_wickets , 0)                          AS total_wickets,
        CASE 
            WHEN COALESCE(bwt.balls_bowled ,0) > 0
                 THEN ROUND( bwt.runs_conceded * 6.0 / bwt.balls_bowled , 4)
            ELSE NULL
        END                                                       AS economy_rate,
        COALESCE(bb.best_figures , '')                           AS best_bowling
    FROM player                AS p
    LEFT JOIN most_role         AS mr   ON mr.player_id  = p.player_id
    LEFT JOIN matches_played    AS mp   ON mp.player_id  = p.player_id
    LEFT JOIN batting_totals    AS bt   ON bt.player_id  = p.player_id
    LEFT JOIN dismissals        AS d    ON d.player_id   = p.player_id
    LEFT JOIN bowling_totals    AS bwt  ON bwt.player_id = p.player_id
    LEFT JOIN best_bowling      AS bb   ON bb.player_id  = p.player_id
)

SELECT *
FROM final_stats
ORDER BY player_id;