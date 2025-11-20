WITH home_wins AS (
    SELECT 
        "home_team_api_id"       AS team_api_id,
        COUNT(*)                 AS wins
    FROM "Match"
    WHERE "home_team_goal" > "away_team_goal"
    GROUP BY "home_team_api_id"
),
away_wins AS (
    SELECT 
        "away_team_api_id"       AS team_api_id,
        COUNT(*)                 AS wins
    FROM "Match"
    WHERE "away_team_goal" > "home_team_goal"
    GROUP BY "away_team_api_id"
),
all_wins AS (
    SELECT 
        team_api_id,
        SUM(wins) AS total_wins
    FROM (
        SELECT * FROM home_wins
        UNION ALL
        SELECT * FROM away_wins
    )
    GROUP BY team_api_id
)
SELECT 
    t."team_long_name" AS team_name,
    aw."total_wins"
FROM all_wins aw
JOIN "Team" t
  ON t."team_api_id" = aw."team_api_id"
ORDER BY aw."total_wins" DESC,
         t."team_long_name"
LIMIT 10;