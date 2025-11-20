WITH home AS (                 -- goals scored at home per team & season
    SELECT 
        season,
        home_team_api_id     AS team_id,
        SUM(home_team_goal)  AS season_goals
    FROM Match
    WHERE home_team_api_id IS NOT NULL
    GROUP BY season, home_team_api_id
),
away AS (                      -- goals scored away per team & season
    SELECT 
        season,
        away_team_api_id     AS team_id,
        SUM(away_team_goal)  AS season_goals
    FROM Match
    WHERE away_team_api_id IS NOT NULL
    GROUP BY season, away_team_api_id
),
team_season_totals AS (        -- union the two directions
    SELECT * FROM home
    UNION ALL
    SELECT * FROM away
),
team_best_season AS (          -- each team’s highest-scoring season
    SELECT
        team_id,
        MAX(season_goals) AS max_season_goals
    FROM team_season_totals
    GROUP BY team_id
),
ordered AS (                   -- order the maxima to locate the median
    SELECT
        max_season_goals,
        ROW_NUMBER() OVER (ORDER BY max_season_goals) AS rn,
        COUNT(*)  OVER ()                                   AS cnt
    FROM team_best_season
)
SELECT 
    ROUND(AVG(max_season_goals),4) AS median_highest_season_goals
FROM   ordered
WHERE  rn IN ( (cnt + 1) / 2, (cnt + 2) / 2 );   -- handles both odd & even counts