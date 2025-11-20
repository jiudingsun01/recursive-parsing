WITH win_teams AS (
    /* home-side victories */
    SELECT "home_team_api_id" AS team_api_id
    FROM "Match"
    WHERE "home_team_goal" > "away_team_goal"
    
    UNION ALL
    
    /* away-side victories */
    SELECT "away_team_api_id"
    FROM "Match"
    WHERE "away_team_goal" > "home_team_goal"
)

SELECT
    T."team_long_name"     AS team_name,
    COUNT(*)               AS total_wins
FROM win_teams  W
JOIN "Team"     T ON T."team_api_id" = W.team_api_id
GROUP BY W.team_api_id
ORDER BY total_wins DESC, team_name
LIMIT 10;