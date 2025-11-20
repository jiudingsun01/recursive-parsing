WITH filtered_match AS (
    -- keep only matches with a clear winner (no draws)
    SELECT  id,
            home_team_api_id,
            away_team_api_id,
            CASE WHEN home_team_goal > away_team_goal 
                 THEN home_team_api_id 
                 ELSE away_team_api_id 
            END AS winner_team_api_id,
            home_player_1, home_player_2, home_player_3, home_player_4, home_player_5,
            home_player_6, home_player_7, home_player_8, home_player_9, home_player_10, home_player_11,
            away_player_1, away_player_2, away_player_3, away_player_4, away_player_5,
            away_player_6, away_player_7, away_player_8, away_player_9, away_player_10, away_player_11
    FROM Match
    WHERE home_team_goal <> away_team_goal
),
player_match AS (
    -- un-pivot the 22 player columns into one column (player_api_id)
    SELECT id AS match_id, home_team_api_id AS team_api_id, winner_team_api_id, home_player_1  AS player_api_id FROM filtered_match WHERE home_player_1  IS NOT NULL UNION ALL
    SELECT id,            home_team_api_id,            winner_team_api_id, home_player_2  FROM filtered_match WHERE home_player_2  IS NOT NULL UNION ALL
    SELECT id,            home_team_api_id,            winner_team_api_id, home_player_3  FROM filtered_match WHERE home_player_3  IS NOT NULL UNION ALL
    SELECT id,            home_team_api_id,            winner_team_api_id, home_player_4  FROM filtered_match WHERE home_player_4  IS NOT NULL UNION ALL
    SELECT id,            home_team_api_id,            winner_team_api_id, home_player_5  FROM filtered_match WHERE home_player_5  IS NOT NULL UNION ALL
    SELECT id,            home_team_api_id,            winner_team_api_id, home_player_6  FROM filtered_match WHERE home_player_6  IS NOT NULL UNION ALL
    SELECT id,            home_team_api_id,            winner_team_api_id, home_player_7  FROM filtered_match WHERE home_player_7  IS NOT NULL UNION ALL
    SELECT id,            home_team_api_id,            winner_team_api_id, home_player_8  FROM filtered_match WHERE home_player_8  IS NOT NULL UNION ALL
    SELECT id,            home_team_api_id,            winner_team_api_id, home_player_9  FROM filtered_match WHERE home_player_9  IS NOT NULL UNION ALL
    SELECT id,            home_team_api_id,            winner_team_api_id, home_player_10 FROM filtered_match WHERE home_player_10 IS NOT NULL UNION ALL
    SELECT id,            home_team_api_id,            winner_team_api_id, home_player_11 FROM filtered_match WHERE home_player_11 IS NOT NULL UNION ALL
    SELECT id,            away_team_api_id,            winner_team_api_id, away_player_1  FROM filtered_match WHERE away_player_1  IS NOT NULL UNION ALL
    SELECT id,            away_team_api_id,            winner_team_api_id, away_player_2  FROM filtered_match WHERE away_player_2  IS NOT NULL UNION ALL
    SELECT id,            away_team_api_id,            winner_team_api_id, away_player_3  FROM filtered_match WHERE away_player_3  IS NOT NULL UNION ALL
    SELECT id,            away_team_api_id,            winner_team_api_id, away_player_4  FROM filtered_match WHERE away_player_4  IS NOT NULL UNION ALL
    SELECT id,            away_team_api_id,            winner_team_api_id, away_player_5  FROM filtered_match WHERE away_player_5  IS NOT NULL UNION ALL
    SELECT id,            away_team_api_id,            winner_team_api_id, away_player_6  FROM filtered_match WHERE away_player_6  IS NOT NULL UNION ALL
    SELECT id,            away_team_api_id,            winner_team_api_id, away_player_7  FROM filtered_match WHERE away_player_7  IS NOT NULL UNION ALL
    SELECT id,            away_team_api_id,            winner_team_api_id, away_player_8  FROM filtered_match WHERE away_player_8  IS NOT NULL UNION ALL
    SELECT id,            away_team_api_id,            winner_team_api_id, away_player_9  FROM filtered_match WHERE away_player_9  IS NOT NULL UNION ALL
    SELECT id,            away_team_api_id,            winner_team_api_id, away_player_10 FROM filtered_match WHERE away_player_10 IS NOT NULL UNION ALL
    SELECT id,            away_team_api_id,            winner_team_api_id, away_player_11 FROM filtered_match WHERE away_player_11 IS NOT NULL
),
player_outcome AS (
    -- mark each appearance as win or loss for the player’s team
    SELECT  player_api_id,
            CASE WHEN team_api_id = winner_team_api_id THEN 'win' ELSE 'loss' END AS outcome
    FROM player_match
),
win_counts AS (
    SELECT player_api_id, COUNT(*) AS win_count
    FROM player_outcome
    WHERE outcome = 'win'
    GROUP BY player_api_id
),
loss_counts AS (
    SELECT player_api_id, COUNT(*) AS loss_count
    FROM player_outcome
    WHERE outcome = 'loss'
    GROUP BY player_api_id
),
max_win AS (
    SELECT player_api_id, win_count
    FROM win_counts
    ORDER BY win_count DESC
    LIMIT 1
),
max_loss AS (
    SELECT player_api_id, loss_count
    FROM loss_counts
    ORDER BY loss_count DESC
    LIMIT 1
)
-- final answer: player with most wins and player with most losses
SELECT 'most_wins' AS category,
       p.player_name,
       mw.win_count AS matches
FROM   max_win mw
JOIN   Player p ON p.player_api_id = mw.player_api_id

UNION ALL

SELECT 'most_losses',
       p.player_name,
       ml.loss_count
FROM   max_loss ml
JOIN   Player p ON p.player_api_id = ml.player_api_id;