WITH
--------------------------------------------------------------------
-- 1. every player that took part in a WON match
--------------------------------------------------------------------
winner_players AS (
    /* home side wins */
    SELECT home_player_1 AS player_id FROM Match WHERE home_team_goal > away_team_goal AND home_player_1 IS NOT NULL UNION ALL
    SELECT home_player_2 FROM Match WHERE home_team_goal > away_team_goal AND home_player_2 IS NOT NULL UNION ALL
    SELECT home_player_3 FROM Match WHERE home_team_goal > away_team_goal AND home_player_3 IS NOT NULL UNION ALL
    SELECT home_player_4 FROM Match WHERE home_team_goal > away_team_goal AND home_player_4 IS NOT NULL UNION ALL
    SELECT home_player_5 FROM Match WHERE home_team_goal > away_team_goal AND home_player_5 IS NOT NULL UNION ALL
    SELECT home_player_6 FROM Match WHERE home_team_goal > away_team_goal AND home_player_6 IS NOT NULL UNION ALL
    SELECT home_player_7 FROM Match WHERE home_team_goal > away_team_goal AND home_player_7 IS NOT NULL UNION ALL
    SELECT home_player_8 FROM Match WHERE home_team_goal > away_team_goal AND home_player_8 IS NOT NULL UNION ALL
    SELECT home_player_9 FROM Match WHERE home_team_goal > away_team_goal AND home_player_9 IS NOT NULL UNION ALL
    SELECT home_player_10 FROM Match WHERE home_team_goal > away_team_goal AND home_player_10 IS NOT NULL UNION ALL
    SELECT home_player_11 FROM Match WHERE home_team_goal > away_team_goal AND home_player_11 IS NOT NULL UNION ALL

    /* away side wins */
    SELECT away_player_1 FROM Match WHERE away_team_goal > home_team_goal AND away_player_1 IS NOT NULL UNION ALL
    SELECT away_player_2 FROM Match WHERE away_team_goal > home_team_goal AND away_player_2 IS NOT NULL UNION ALL
    SELECT away_player_3 FROM Match WHERE away_team_goal > home_team_goal AND away_player_3 IS NOT NULL UNION ALL
    SELECT away_player_4 FROM Match WHERE away_team_goal > home_team_goal AND away_player_4 IS NOT NULL UNION ALL
    SELECT away_player_5 FROM Match WHERE away_team_goal > home_team_goal AND away_player_5 IS NOT NULL UNION ALL
    SELECT away_player_6 FROM Match WHERE away_team_goal > home_team_goal AND away_player_6 IS NOT NULL UNION ALL
    SELECT away_player_7 FROM Match WHERE away_team_goal > home_team_goal AND away_player_7 IS NOT NULL UNION ALL
    SELECT away_player_8 FROM Match WHERE away_team_goal > home_team_goal AND away_player_8 IS NOT NULL UNION ALL
    SELECT away_player_9 FROM Match WHERE away_team_goal > home_team_goal AND away_player_9 IS NOT NULL UNION ALL
    SELECT away_player_10 FROM Match WHERE away_team_goal > home_team_goal AND away_player_10 IS NOT NULL UNION ALL
    SELECT away_player_11 FROM Match WHERE away_team_goal > home_team_goal AND away_player_11 IS NOT NULL
),
--------------------------------------------------------------------
-- 2. every player that took part in a LOST match
--------------------------------------------------------------------
loser_players AS (
    /* home side loses */
    SELECT home_player_1 AS player_id FROM Match WHERE home_team_goal < away_team_goal AND home_player_1 IS NOT NULL UNION ALL
    SELECT home_player_2 FROM Match WHERE home_team_goal < away_team_goal AND home_player_2 IS NOT NULL UNION ALL
    SELECT home_player_3 FROM Match WHERE home_team_goal < away_team_goal AND home_player_3 IS NOT NULL UNION ALL
    SELECT home_player_4 FROM Match WHERE home_team_goal < away_team_goal AND home_player_4 IS NOT NULL UNION ALL
    SELECT home_player_5 FROM Match WHERE home_team_goal < away_team_goal AND home_player_5 IS NOT NULL UNION ALL
    SELECT home_player_6 FROM Match WHERE home_team_goal < away_team_goal AND home_player_6 IS NOT NULL UNION ALL
    SELECT home_player_7 FROM Match WHERE home_team_goal < away_team_goal AND home_player_7 IS NOT NULL UNION ALL
    SELECT home_player_8 FROM Match WHERE home_team_goal < away_team_goal AND home_player_8 IS NOT NULL UNION ALL
    SELECT home_player_9 FROM Match WHERE home_team_goal < away_team_goal AND home_player_9 IS NOT NULL UNION ALL
    SELECT home_player_10 FROM Match WHERE home_team_goal < away_team_goal AND home_player_10 IS NOT NULL UNION ALL
    SELECT home_player_11 FROM Match WHERE home_team_goal < away_team_goal AND home_player_11 IS NOT NULL UNION ALL

    /* away side loses */
    SELECT away_player_1 FROM Match WHERE away_team_goal < home_team_goal AND away_player_1 IS NOT NULL UNION ALL
    SELECT away_player_2 FROM Match WHERE away_team_goal < home_team_goal AND away_player_2 IS NOT NULL UNION ALL
    SELECT away_player_3 FROM Match WHERE away_team_goal < home_team_goal AND away_player_3 IS NOT NULL UNION ALL
    SELECT away_player_4 FROM Match WHERE away_team_goal < home_team_goal AND away_player_4 IS NOT NULL UNION ALL
    SELECT away_player_5 FROM Match WHERE away_team_goal < home_team_goal AND away_player_5 IS NOT NULL UNION ALL
    SELECT away_player_6 FROM Match WHERE away_team_goal < home_team_goal AND away_player_6 IS NOT NULL UNION ALL
    SELECT away_player_7 FROM Match WHERE away_team_goal < home_team_goal AND away_player_7 IS NOT NULL UNION ALL
    SELECT away_player_8 FROM Match WHERE away_team_goal < home_team_goal AND away_player_8 IS NOT NULL UNION ALL
    SELECT away_player_9 FROM Match WHERE away_team_goal < home_team_goal AND away_player_9 IS NOT NULL UNION ALL
    SELECT away_player_10 FROM Match WHERE away_team_goal < home_team_goal AND away_player_10 IS NOT NULL UNION ALL
    SELECT away_player_11 FROM Match WHERE away_team_goal < home_team_goal AND away_player_11 IS NOT NULL
),
--------------------------------------------------------------------
-- 3. count wins / losses per player
--------------------------------------------------------------------
wins AS (
    SELECT player_id, COUNT(*) AS win_matches
    FROM winner_players
    GROUP BY player_id
),
losses AS (
    SELECT player_id, COUNT(*) AS loss_matches
    FROM loser_players
    GROUP BY player_id
),
--------------------------------------------------------------------
-- 4. pick the players with the maximum #wins / #losses
--------------------------------------------------------------------
max_win AS (
    SELECT player_id, win_matches
    FROM wins
    WHERE win_matches = (SELECT MAX(win_matches) FROM wins)
),
max_loss AS (
    SELECT player_id, loss_matches
    FROM losses
    WHERE loss_matches = (SELECT MAX(loss_matches) FROM losses)
)
--------------------------------------------------------------------
-- 5. report the names together with their match counts
--------------------------------------------------------------------
SELECT 'most_wins'  AS category,
       p.player_name,
       mw.win_matches AS match_count
FROM   max_win AS mw
JOIN   Player AS p
       ON p.player_api_id = mw.player_id

UNION ALL

SELECT 'most_losses',
       p.player_name,
       ml.loss_matches
FROM   max_loss AS ml
JOIN   Player AS p
       ON p.player_api_id = ml.player_id;