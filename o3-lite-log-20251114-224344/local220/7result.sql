WITH player_results AS (
    /* Home players */
    SELECT "home_player_1"  AS player_id,
           CASE WHEN "home_team_goal" > "away_team_goal" THEN 'win'
                WHEN "home_team_goal" < "away_team_goal" THEN 'loss'
           END                                                   AS result
    FROM   "Match"
    UNION ALL
    SELECT "home_player_2", CASE WHEN home_team_goal > away_team_goal THEN 'win'
                                 WHEN home_team_goal < away_team_goal THEN 'loss'
                            END
    FROM   "Match"
    UNION ALL
    SELECT "home_player_3", CASE WHEN home_team_goal > away_team_goal THEN 'win'
                                 WHEN home_team_goal < away_team_goal THEN 'loss'
                            END
    FROM   "Match"
    UNION ALL
    SELECT "home_player_4", CASE WHEN home_team_goal > away_team_goal THEN 'win'
                                 WHEN home_team_goal < away_team_goal THEN 'loss'
                            END
    FROM   "Match"
    UNION ALL
    SELECT "home_player_5", CASE WHEN home_team_goal > away_team_goal THEN 'win'
                                 WHEN home_team_goal < away_team_goal THEN 'loss'
                            END
    FROM   "Match"
    UNION ALL
    SELECT "home_player_6", CASE WHEN home_team_goal > away_team_goal THEN 'win'
                                 WHEN home_team_goal < away_team_goal THEN 'loss'
                            END
    FROM   "Match"
    UNION ALL
    SELECT "home_player_7", CASE WHEN home_team_goal > away_team_goal THEN 'win'
                                 WHEN home_team_goal < away_team_goal THEN 'loss'
                            END
    FROM   "Match"
    UNION ALL
    SELECT "home_player_8", CASE WHEN home_team_goal > away_team_goal THEN 'win'
                                 WHEN home_team_goal < away_team_goal THEN 'loss'
                            END
    FROM   "Match"
    UNION ALL
    SELECT "home_player_9", CASE WHEN home_team_goal > away_team_goal THEN 'win'
                                 WHEN home_team_goal < away_team_goal THEN 'loss'
                            END
    FROM   "Match"
    UNION ALL
    SELECT "home_player_10", CASE WHEN home_team_goal > away_team_goal THEN 'win'
                                  WHEN home_team_goal < away_team_goal THEN 'loss'
                             END
    FROM   "Match"
    UNION ALL
    SELECT "home_player_11", CASE WHEN home_team_goal > away_team_goal THEN 'win'
                                  WHEN home_team_goal < away_team_goal THEN 'loss'
                             END
    FROM   "Match"

    /* Away players */
    UNION ALL
    SELECT "away_player_1", CASE WHEN away_team_goal > home_team_goal THEN 'win'
                                 WHEN away_team_goal < home_team_goal THEN 'loss'
                            END
    FROM   "Match"
    UNION ALL
    SELECT "away_player_2", CASE WHEN away_team_goal > home_team_goal THEN 'win'
                                 WHEN away_team_goal < home_team_goal THEN 'loss'
                            END
    FROM   "Match"
    UNION ALL
    SELECT "away_player_3", CASE WHEN away_team_goal > home_team_goal THEN 'win'
                                 WHEN away_team_goal < home_team_goal THEN 'loss'
                            END
    FROM   "Match"
    UNION ALL
    SELECT "away_player_4", CASE WHEN away_team_goal > home_team_goal THEN 'win'
                                 WHEN away_team_goal < home_team_goal THEN 'loss'
                            END
    FROM   "Match"
    UNION ALL
    SELECT "away_player_5", CASE WHEN away_team_goal > home_team_goal THEN 'win'
                                 WHEN away_team_goal < home_team_goal THEN 'loss'
                            END
    FROM   "Match"
    UNION ALL
    SELECT "away_player_6", CASE WHEN away_team_goal > home_team_goal THEN 'win'
                                 WHEN away_team_goal < home_team_goal THEN 'loss'
                            END
    FROM   "Match"
    UNION ALL
    SELECT "away_player_7", CASE WHEN away_team_goal > home_team_goal THEN 'win'
                                 WHEN away_team_goal < home_team_goal THEN 'loss'
                            END
    FROM   "Match"
    UNION ALL
    SELECT "away_player_8", CASE WHEN away_team_goal > home_team_goal THEN 'win'
                                 WHEN away_team_goal < home_team_goal THEN 'loss'
                            END
    FROM   "Match"
    UNION ALL
    SELECT "away_player_9", CASE WHEN away_team_goal > home_team_goal THEN 'win'
                                 WHEN away_team_goal < home_team_goal THEN 'loss'
                            END
    FROM   "Match"
    UNION ALL
    SELECT "away_player_10", CASE WHEN away_team_goal > home_team_goal THEN 'win'
                                  WHEN away_team_goal < home_team_goal THEN 'loss'
                             END
    FROM   "Match"
    UNION ALL
    SELECT "away_player_11", CASE WHEN away_team_goal > home_team_goal THEN 'win'
                                  WHEN away_team_goal < home_team_goal THEN 'loss'
                             END
    FROM   "Match"
)
, filtered_results AS (
    SELECT player_id,
           result
    FROM   player_results
    WHERE  player_id IS NOT NULL    -- only count appearances
       AND result IS NOT NULL       -- ignore draws
)
, aggregated AS (
    SELECT player_id,
           SUM(CASE WHEN result = 'win'  THEN 1 ELSE 0 END) AS win_cnt,
           SUM(CASE WHEN result = 'loss' THEN 1 ELSE 0 END) AS loss_cnt
    FROM   filtered_results
    GROUP BY player_id
)
, max_win AS (
    SELECT player_id, win_cnt
    FROM   aggregated
    WHERE  win_cnt = (SELECT MAX(win_cnt) FROM aggregated)
)
, max_loss AS (
    SELECT player_id, loss_cnt
    FROM   aggregated
    WHERE  loss_cnt = (SELECT MAX(loss_cnt) FROM aggregated)
)
SELECT p.player_name AS player_with_most_wins,
       mw.win_cnt    AS wins_count
FROM   max_win mw
JOIN   Player p
  ON   p.player_api_id = mw.player_id

UNION ALL

SELECT p.player_name AS player_with_most_losses,
       ml.loss_cnt   AS losses_count
FROM   max_loss ml
JOIN   Player p
  ON   p.player_api_id = ml.player_id;