SELECT
    t.team_long_name AS team_name,
    w.wins
FROM (
    /* collect each match winner (home or away) */
    SELECT
        team_api_id,
        COUNT(*) AS wins
    FROM (
        /* home wins */
        SELECT home_team_api_id AS team_api_id
        FROM Match
        WHERE home_team_goal > away_team_goal
        
        UNION ALL
        
        /* away wins */
        SELECT away_team_api_id AS team_api_id
        FROM Match
        WHERE away_team_goal > home_team_goal
    ) AS winners
    GROUP BY team_api_id
) AS w
JOIN Team AS t
    ON t.team_api_id = w.team_api_id
ORDER BY w.wins DESC
LIMIT 10;