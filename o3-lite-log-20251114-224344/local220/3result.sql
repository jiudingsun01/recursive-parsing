WITH player_matches AS (
    /* home side (11 players) */
    SELECT match_api_id,
           home_team_api_id                           AS team_api_id,
           home_team_goal                             AS goals_for,
           away_team_goal                             AS goals_against,
           home_player_1                              AS player_id
    FROM   Match
    UNION ALL
    SELECT match_api_id, home_team_api_id, home_team_goal, away_team_goal, home_player_2  FROM Match
    UNION ALL
    SELECT match_api_id, home_team_api_id, home_team_goal, away_team_goal, home_player_3  FROM Match
    UNION ALL
    SELECT match_api_id, home_team_api_id, home_team_goal, away_team_goal, home_player_4  FROM Match
    UNION ALL
    SELECT match_api_id, home_team_api_id, home_team_goal, away_team_goal, home_player_5  FROM Match
    UNION ALL
    SELECT match_api_id, home_team_api_id, home_team_goal, away_team_goal, home_player_6  FROM Match
    UNION ALL
    SELECT match_api_id, home_team_api_id, home_team_goal, away_team_goal, home_player_7  FROM Match
    UNION ALL
    SELECT match_api_id, home_team_api_id, home_team_goal, away_team_goal, home_player_8  FROM Match
    UNION ALL
    SELECT match_api_id, home_team_api_id, home_team_goal, away_team_goal, home_player_9  FROM Match
    UNION ALL
    SELECT match_api_id, home_team_api_id, home_team_goal, away_team_goal, home_player_10 FROM Match
    UNION ALL
    SELECT match_api_id, home_team_api_id, home_team_goal, away_team_goal, home_player_11 FROM Match

    /* away side (11 players) */
    UNION ALL
    SELECT match_api_id, away_team_api_id, away_team_goal, home_team_goal, away_player_1  FROM Match
    UNION ALL
    SELECT match_api_id, away_team_api_id, away_team_goal, home_team_goal, away_player_2  FROM Match
    UNION ALL
    SELECT match_api_id, away_team_api_id, away_team_goal, home_team_goal, away_player_3  FROM Match
    UNION ALL
    SELECT match_api_id, away_team_api_id, away_team_goal, home_team_goal, away_player_4  FROM Match
    UNION ALL
    SELECT match_api_id, away_team_api_id, away_team_goal, home_team_goal, away_player_5  FROM Match
    UNION ALL
    SELECT match_api_id, away_team_api_id, away_team_goal, home_team_goal, away_player_6  FROM Match
    UNION ALL
    SELECT match_api_id, away_team_api_id, away_team_goal, home_team_goal, away_player_7  FROM Match
    UNION ALL
    SELECT match_api_id, away_team_api_id, away_team_goal, home_team_goal, away_player_8  FROM Match
    UNION ALL
    SELECT match_api_id, away_team_api_id, away_team_goal, home_team_goal, away_player_9  FROM Match
    UNION ALL
    SELECT match_api_id, away_team_api_id, away_team_goal, home_team_goal, away_player_10 FROM Match
    UNION ALL
    SELECT match_api_id, away_team_api_id, away_team_goal, home_team_goal, away_player_11 FROM Match
),
player_results AS (
    /* keep only real participations and decide match outcome from player's side */
    SELECT player_id,
           CASE
               WHEN goals_for > goals_against THEN 'win'
               WHEN goals_for < goals_against THEN 'loss'
           END                                              AS outcome
    FROM   player_matches
    WHERE  player_id IS NOT NULL
      AND  goals_for <> goals_against                      /* ignore draws */
),
player_counts AS (
    SELECT player_id,
           outcome,
           COUNT(*) AS games
    FROM   player_results
    GROUP  BY player_id, outcome
),
max_counts AS (
    SELECT 'win'  AS outcome, MAX(games) AS max_games FROM player_counts WHERE outcome = 'win'
    UNION ALL
    SELECT 'loss', MAX(games)            FROM player_counts WHERE outcome = 'loss'
),
top_players AS (
    SELECT pc.outcome,
           pc.player_id,
           pc.games
    FROM   player_counts pc
           JOIN max_counts mc
                 ON pc.outcome = mc.outcome
                AND pc.games   = mc.max_games
)
SELECT tp.outcome,
       p.player_name,
       tp.games AS matches_played
FROM   top_players tp
       JOIN Player p
         ON p.player_api_id = tp.player_id;