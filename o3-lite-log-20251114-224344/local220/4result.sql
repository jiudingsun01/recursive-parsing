WITH player_matches AS (
    /* every (non-null) player that actually appeared in a match */
    SELECT id AS match_id,
           home_team_api_id AS team_api_id,
           home_team_goal     AS goals_for,
           away_team_goal     AS goals_against,
           home_player_1      AS player_api_id
    FROM   Match WHERE home_player_1 IS NOT NULL
    UNION ALL SELECT id, home_team_api_id, home_team_goal, away_team_goal, home_player_2  FROM Match WHERE home_player_2  IS NOT NULL
    UNION ALL SELECT id, home_team_api_id, home_team_goal, away_team_goal, home_player_3  FROM Match WHERE home_player_3  IS NOT NULL
    UNION ALL SELECT id, home_team_api_id, home_team_goal, away_team_goal, home_player_4  FROM Match WHERE home_player_4  IS NOT NULL
    UNION ALL SELECT id, home_team_api_id, home_team_goal, away_team_goal, home_player_5  FROM Match WHERE home_player_5  IS NOT NULL
    UNION ALL SELECT id, home_team_api_id, home_team_goal, away_team_goal, home_player_6  FROM Match WHERE home_player_6  IS NOT NULL
    UNION ALL SELECT id, home_team_api_id, home_team_goal, away_team_goal, home_player_7  FROM Match WHERE home_player_7  IS NOT NULL
    UNION ALL SELECT id, home_team_api_id, home_team_goal, away_team_goal, home_player_8  FROM Match WHERE home_player_8  IS NOT NULL
    UNION ALL SELECT id, home_team_api_id, home_team_goal, away_team_goal, home_player_9  FROM Match WHERE home_player_9  IS NOT NULL
    UNION ALL SELECT id, home_team_api_id, home_team_goal, away_team_goal, home_player_10 FROM Match WHERE home_player_10 IS NOT NULL
    UNION ALL SELECT id, home_team_api_id, home_team_goal, away_team_goal, home_player_11 FROM Match WHERE home_player_11 IS NOT NULL

    UNION ALL SELECT id, away_team_api_id, away_team_goal, home_team_goal, away_player_1  FROM Match WHERE away_player_1  IS NOT NULL
    UNION ALL SELECT id, away_team_api_id, away_team_goal, home_team_goal, away_player_2  FROM Match WHERE away_player_2  IS NOT NULL
    UNION ALL SELECT id, away_team_api_id, away_team_goal, home_team_goal, away_player_3  FROM Match WHERE away_player_3  IS NOT NULL
    UNION ALL SELECT id, away_team_api_id, away_team_goal, home_team_goal, away_player_4  FROM Match WHERE away_player_4  IS NOT NULL
    UNION ALL SELECT id, away_team_api_id, away_team_goal, home_team_goal, away_player_5  FROM Match WHERE away_player_5  IS NOT NULL
    UNION ALL SELECT id, away_team_api_id, away_team_goal, home_team_goal, away_player_6  FROM Match WHERE away_player_6  IS NOT NULL
    UNION ALL SELECT id, away_team_api_id, away_team_goal, home_team_goal, away_player_7  FROM Match WHERE away_player_7  IS NOT NULL
    UNION ALL SELECT id, away_team_api_id, away_team_goal, home_team_goal, away_player_8  FROM Match WHERE away_player_8  IS NOT NULL
    UNION ALL SELECT id, away_team_api_id, away_team_goal, home_team_goal, away_player_9  FROM Match WHERE away_player_9  IS NOT NULL
    UNION ALL SELECT id, away_team_api_id, away_team_goal, home_team_goal, away_player_10 FROM Match WHERE away_player_10 IS NOT NULL
    UNION ALL SELECT id, away_team_api_id, away_team_goal, home_team_goal, away_player_11 FROM Match WHERE away_player_11 IS NOT NULL
),
player_outcome AS (
    /* classify the result from the perspective of each player’s team */
    SELECT player_api_id,
           CASE
               WHEN goals_for > goals_against THEN 'win'
               WHEN goals_for < goals_against THEN 'loss'
               ELSE 'draw'
           END AS outcome
    FROM   player_matches
),
player_stats AS (
    /* count wins and losses per player (draws ignored) */
    SELECT player_api_id,
           SUM(CASE WHEN outcome = 'win'  THEN 1 ELSE 0 END) AS wins,
           SUM(CASE WHEN outcome = 'loss' THEN 1 ELSE 0 END) AS losses
    FROM   player_outcome
    WHERE  outcome <> 'draw'
    GROUP  BY player_api_id
),
max_values AS (
    SELECT MAX(wins)   AS max_wins,
           MAX(losses) AS max_losses
    FROM   player_stats
)
SELECT 'Most Wins'   AS category,
       p.player_name,
       ps.wins        AS matches
FROM   player_stats ps
JOIN   max_values mv           ON ps.wins   = mv.max_wins
JOIN   Player      p           ON p.player_api_id = ps.player_api_id

UNION ALL

SELECT 'Most Losses',
       p.player_name,
       ps.losses      AS matches
FROM   player_stats ps
JOIN   max_values mv           ON ps.losses = mv.max_losses
JOIN   Player      p           ON p.player_api_id = ps.player_api_id;