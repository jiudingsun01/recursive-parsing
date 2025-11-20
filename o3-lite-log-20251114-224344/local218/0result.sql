WITH goals_per_team_season AS (          -- goals each team scores in every season
    SELECT
        team_api_id,
        season,
        SUM(goals) AS season_goals
    FROM (
        SELECT 
            "home_team_api_id" AS team_api_id,
            season,
            "home_team_goal"   AS goals
        FROM "Match"
        UNION ALL
        SELECT 
            "away_team_api_id" AS team_api_id,
            season,
            "away_team_goal"   AS goals
        FROM "Match"
    )
    GROUP BY team_api_id, season
),
highest_per_team AS (                   -- best (highest-scoring) season for each team
    SELECT 
        team_api_id,
        MAX(season_goals) AS highest_goals
    FROM goals_per_team_season
    GROUP BY team_api_id
),
ordered AS (                             -- order the highest-season goals to find median
    SELECT
        highest_goals,
        ROW_NUMBER() OVER (ORDER BY highest_goals)            AS rn,
        COUNT(*)      OVER ()                                 AS cnt
    FROM highest_per_team
)
SELECT 
    ROUND(AVG(highest_goals), 4) AS median_highest_season_goals
FROM ordered
WHERE rn IN ( (cnt + 1) / 2, (cnt + 2) / 2 );   -- handles both odd & even counts