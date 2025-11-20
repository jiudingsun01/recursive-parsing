WITH
    home_wins AS (
        SELECT 
            "home_team_api_id"       AS team_id,
            COUNT(*)                 AS wins
        FROM "Match"
        WHERE "home_team_goal" > "away_team_goal"
        GROUP BY "home_team_api_id"
    ),
    away_wins AS (
        SELECT 
            "away_team_api_id"       AS team_id,
            COUNT(*)                 AS wins
        FROM "Match"
        WHERE "away_team_goal" > "home_team_goal"
        GROUP BY "away_team_api_id"
    ),
    all_wins AS (
        SELECT team_id, wins FROM home_wins
        UNION ALL
        SELECT team_id, wins FROM away_wins
    ),
    total_wins AS (
        SELECT 
            team_id,
            SUM(wins) AS total_wins
        FROM all_wins
        GROUP BY team_id
    )
SELECT 
    t."team_long_name" AS team_name,
    tw.total_wins
FROM total_wins tw
JOIN "Team" t
  ON t."team_api_id" = tw.team_id
ORDER BY tw.total_wins DESC, team_name
LIMIT 10;