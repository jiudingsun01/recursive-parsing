WITH wins AS (
    /* collect every winning team for each match */
    SELECT home_team_api_id AS team_id
    FROM Match
    WHERE home_team_goal > away_team_goal
    
    UNION ALL
    
    SELECT away_team_api_id
    FROM Match
    WHERE away_team_goal > home_team_goal
),
win_counts AS (
    /* count wins per team */
    SELECT 
        team_id,
        COUNT(*) AS wins
    FROM wins
    GROUP BY team_id
)
SELECT
    t.team_long_name   AS team_name,
    wc.wins
FROM win_counts wc
JOIN Team t
  ON t.team_api_id = wc.team_id
ORDER BY
    wc.wins DESC
LIMIT 10;