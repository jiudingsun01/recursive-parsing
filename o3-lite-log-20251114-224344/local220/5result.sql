WITH player_results AS (

    /* ----------  HOME TEAM PLAYERS  ---------- */
    SELECT m.home_player_1 AS player_api_id,
           CASE WHEN m.home_team_goal > m.away_team_goal THEN 1 ELSE 0 END AS win,
           CASE WHEN m.home_team_goal < m.away_team_goal THEN 1 ELSE 0 END AS loss
    FROM "Match" m
    WHERE m.home_player_1 IS NOT NULL
      AND m.home_team_goal IS NOT NULL
      AND m.away_team_goal IS NOT NULL
      AND m.home_team_goal <> m.away_team_goal
    UNION ALL
    SELECT m.home_player_2, 
           CASE WHEN m.home_team_goal > m.away_team_goal THEN 1 ELSE 0 END,
           CASE WHEN m.home_team_goal < m.away_team_goal THEN 1 ELSE 0 END
    FROM "Match" m
    WHERE m.home_player_2 IS NOT NULL
      AND m.home_team_goal IS NOT NULL
      AND m.away_team_goal IS NOT NULL
      AND m.home_team_goal <> m.away_team_goal
    UNION ALL
    SELECT m.home_player_3, 
           CASE WHEN m.home_team_goal > m.away_team_goal THEN 1 ELSE 0 END,
           CASE WHEN m.home_team_goal < m.away_team_goal THEN 1 ELSE 0 END
    FROM "Match" m
    WHERE m.home_player_3 IS NOT NULL
      AND m.home_team_goal IS NOT NULL
      AND m.away_team_goal IS NOT NULL
      AND m.home_team_goal <> m.away_team_goal
    UNION ALL
    SELECT m.home_player_4, 
           CASE WHEN m.home_team_goal > m.away_team_goal THEN 1 ELSE 0 END,
           CASE WHEN m.home_team_goal < m.away_team_goal THEN 1 ELSE 0 END
    FROM "Match" m
    WHERE m.home_player_4 IS NOT NULL
      AND m.home_team_goal IS NOT NULL
      AND m.away_team_goal IS NOT NULL
      AND m.home_team_goal <> m.away_team_goal
    UNION ALL
    SELECT m.home_player_5, 
           CASE WHEN m.home_team_goal > m.away_team_goal THEN 1 ELSE 0 END,
           CASE WHEN m.home_team_goal < m.away_team_goal THEN 1 ELSE 0 END
    FROM "Match" m
    WHERE m.home_player_5 IS NOT NULL
      AND m.home_team_goal IS NOT NULL
      AND m.away_team_goal IS NOT NULL
      AND m.home_team_goal <> m.away_team_goal
    UNION ALL
    SELECT m.home_player_6, 
           CASE WHEN m.home_team_goal > m.away_team_goal THEN 1 ELSE 0 END,
           CASE WHEN m.home_team_goal < m.away_team_goal THEN 1 ELSE 0 END
    FROM "Match" m
    WHERE m.home_player_6 IS NOT NULL
      AND m.home_team_goal IS NOT NULL
      AND m.away_team_goal IS NOT NULL
      AND m.home_team_goal <> m.away_team_goal
    UNION ALL
    SELECT m.home_player_7, 
           CASE WHEN m.home_team_goal > m.away_team_goal THEN 1 ELSE 0 END,
           CASE WHEN m.home_team_goal < m.away_team_goal THEN 1 ELSE 0 END
    FROM "Match" m
    WHERE m.home_player_7 IS NOT NULL
      AND m.home_team_goal IS NOT NULL
      AND m.away_team_goal IS NOT NULL
      AND m.home_team_goal <> m.away_team_goal
    UNION ALL
    SELECT m.home_player_8, 
           CASE WHEN m.home_team_goal > m.away_team_goal THEN 1 ELSE 0 END,
           CASE WHEN m.home_team_goal < m.away_team_goal THEN 1 ELSE 0 END
    FROM "Match" m
    WHERE m.home_player_8 IS NOT NULL
      AND m.home_team_goal IS NOT NULL
      AND m.away_team_goal IS NOT NULL
      AND m.home_team_goal <> m.away_team_goal
    UNION ALL
    SELECT m.home_player_9, 
           CASE WHEN m.home_team_goal > m.away_team_goal THEN 1 ELSE 0 END,
           CASE WHEN m.home_team_goal < m.away_team_goal THEN 1 ELSE 0 END
    FROM "Match" m
    WHERE m.home_player_9 IS NOT NULL
      AND m.home_team_goal IS NOT NULL
      AND m.away_team_goal IS NOT NULL
      AND m.home_team_goal <> m.away_team_goal
    UNION ALL
    SELECT m.home_player_10, 
           CASE WHEN m.home_team_goal > m.away_team_goal THEN 1 ELSE 0 END,
           CASE WHEN m.home_team_goal < m.away_team_goal THEN 1 ELSE 0 END
    FROM "Match" m
    WHERE m.home_player_10 IS NOT NULL
      AND m.home_team_goal IS NOT NULL
      AND m.away_team_goal IS NOT NULL
      AND m.home_team_goal <> m.away_team_goal
    UNION ALL
    SELECT m.home_player_11, 
           CASE WHEN m.home_team_goal > m.away_team_goal THEN 1 ELSE 0 END,
           CASE WHEN m.home_team_goal < m.away_team_goal THEN 1 ELSE 0 END
    FROM "Match" m
    WHERE m.home_player_11 IS NOT NULL
      AND m.home_team_goal IS NOT NULL
      AND m.away_team_goal IS NOT NULL
      AND m.home_team_goal <> m.away_team_goal

    /* ----------  AWAY TEAM PLAYERS  ---------- */
    UNION ALL
    SELECT m.away_player_1, 
           CASE WHEN m.away_team_goal > m.home_team_goal THEN 1 ELSE 0 END,
           CASE WHEN m.away_team_goal < m.home_team_goal THEN 1 ELSE 0 END
    FROM "Match" m
    WHERE m.away_player_1 IS NOT NULL
      AND m.home_team_goal IS NOT NULL
      AND m.away_team_goal IS NOT NULL
      AND m.home_team_goal <> m.away_team_goal
    UNION ALL
    SELECT m.away_player_2, 
           CASE WHEN m.away_team_goal > m.home_team_goal THEN 1 ELSE 0 END,
           CASE WHEN m.away_team_goal < m.home_team_goal THEN 1 ELSE 0 END
    FROM "Match" m
    WHERE m.away_player_2 IS NOT NULL
      AND m.home_team_goal IS NOT NULL
      AND m.away_team_goal IS NOT NULL
      AND m.home_team_goal <> m.away_team_goal
    UNION ALL
    SELECT m.away_player_3, 
           CASE WHEN m.away_team_goal > m.home_team_goal THEN 1 ELSE 0 END,
           CASE WHEN m.away_team_goal < m.home_team_goal THEN 1 ELSE 0 END
    FROM "Match" m
    WHERE m.away_player_3 IS NOT NULL
      AND m.home_team_goal IS NOT NULL
      AND m.away_team_goal IS NOT NULL
      AND m.home_team_goal <> m.away_team_goal
    UNION ALL
    SELECT m.away_player_4, 
           CASE WHEN m.away_team_goal > m.home_team_goal THEN 1 ELSE 0 END,
           CASE WHEN m.away_team_goal < m.home_team_goal THEN 1 ELSE 0 END
    FROM "Match" m
    WHERE m.away_player_4 IS NOT NULL
      AND m.home_team_goal IS NOT NULL
      AND m.away_team_goal IS NOT NULL
      AND m.home_team_goal <> m.away_team_goal
    UNION ALL
    SELECT m.away_player_5, 
           CASE WHEN m.away_team_goal > m.home_team_goal THEN 1 ELSE 0 END,
           CASE WHEN m.away_team_goal < m.home_team_goal THEN 1 ELSE 0 END
    FROM "Match" m
    WHERE m.away_player_5 IS NOT NULL
      AND m.home_team_goal IS NOT NULL
      AND m.away_team_goal IS NOT NULL
      AND m.home_team_goal <> m.away_team_goal
    UNION ALL
    SELECT m.away_player_6, 
           CASE WHEN m.away_team_goal > m.home_team_goal THEN 1 ELSE 0 END,
           CASE WHEN m.away_team_goal < m.home_team_goal THEN 1 ELSE 0 END
    FROM "Match" m
    WHERE m.away_player_6 IS NOT NULL
      AND m.home_team_goal IS NOT NULL
      AND m.away_team_goal IS NOT NULL
      AND m.home_team_goal <> m.away_team_goal
    UNION ALL
    SELECT m.away_player_7, 
           CASE WHEN m.away_team_goal > m.home_team_goal THEN 1 ELSE 0 END,
           CASE WHEN m.away_team_goal < m.home_team_goal THEN 1 ELSE 0 END
    FROM "Match" m
    WHERE m.away_player_7 IS NOT NULL
      AND m.home_team_goal IS NOT NULL
      AND m.away_team_goal IS NOT NULL
      AND m.home_team_goal <> m.away_team_goal
    UNION ALL
    SELECT m.away_player_8, 
           CASE WHEN m.away_team_goal > m.home_team_goal THEN 1 ELSE 0 END,
           CASE WHEN m.away_team_goal < m.home_team_goal THEN 1 ELSE 0 END
    FROM "Match" m
    WHERE m.away_player_8 IS NOT NULL
      AND m.home_team_goal IS NOT NULL
      AND m.away_team_goal IS NOT NULL
      AND m.home_team_goal <> m.away_team_goal
    UNION ALL
    SELECT m.away_player_9, 
           CASE WHEN m.away_team_goal > m.home_team_goal THEN 1 ELSE 0 END,
           CASE WHEN m.away_team_goal < m.home_team_goal THEN 1 ELSE 0 END
    FROM "Match" m
    WHERE m.away_player_9 IS NOT NULL
      AND m.home_team_goal IS NOT NULL
      AND m.away_team_goal IS NOT NULL
      AND m.home_team_goal <> m.away_team_goal
    UNION ALL
    SELECT m.away_player_10, 
           CASE WHEN m.away_team_goal > m.home_team_goal THEN 1 ELSE 0 END,
           CASE WHEN m.away_team_goal < m.home_team_goal THEN 1 ELSE 0 END
    FROM "Match" m
    WHERE m.away_player_10 IS NOT NULL
      AND m.home_team_goal IS NOT NULL
      AND m.away_team_goal IS NOT NULL
      AND m.home_team_goal <> m.away_team_goal
    UNION ALL
    SELECT m.away_player_11, 
           CASE WHEN m.away_team_goal > m.home_team_goal THEN 1 ELSE 0 END,
           CASE WHEN m.away_team_goal < m.home_team_goal THEN 1 ELSE 0 END
    FROM "Match" m
    WHERE m.away_player_11 IS NOT NULL
      AND m.home_team_goal IS NOT NULL
      AND m.away_team_goal IS NOT NULL
      AND m.home_team_goal <> m.away_team_goal
),

aggregated AS (
    SELECT player_api_id,
           SUM(win)  AS wins,
           SUM(loss) AS losses
    FROM player_results
    GROUP BY player_api_id
),

most_wins AS (
    SELECT player_api_id, wins
    FROM aggregated
    WHERE wins = (SELECT MAX(wins) FROM aggregated)
),

most_losses AS (
    SELECT player_api_id, losses
    FROM aggregated
    WHERE losses = (SELECT MAX(losses) FROM aggregated)
)

SELECT 'Most Wins' AS category,
       p.player_name,
       mw.wins AS match_count
FROM most_wins mw
JOIN "Player" p
  ON p.player_api_id = mw.player_api_id

UNION ALL

SELECT 'Most Losses',
       p.player_name,
       ml.losses
FROM most_losses ml
JOIN "Player" p
  ON p.player_api_id = ml.player_api_id;