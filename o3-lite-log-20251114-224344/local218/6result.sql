WITH all_team_goals AS (
    /* one row for every team appearance, carrying the goals it scored */
    SELECT  season,
            home_team_api_id AS team_id,
            COALESCE(home_team_goal,0) AS goals
    FROM    "Match"
    UNION ALL
    SELECT  season,
            away_team_api_id AS team_id,
            COALESCE(away_team_goal,0) AS goals
    FROM    "Match"
),
goals_by_team_season AS (
    /* total goals a team scored in each season */
    SELECT  team_id,
            season,
            SUM(goals) AS season_goals
    FROM    all_team_goals
    GROUP BY team_id, season
),
max_season_goals_per_team AS (
    /* highest-scoring season for every team */
    SELECT  team_id,
            MAX(season_goals) AS max_season_goals
    FROM    goals_by_team_season
    GROUP BY team_id
),
ordered AS (
    /* order the highest-season-goal values and assign row numbers */
    SELECT  max_season_goals,
            ROW_NUMBER() OVER (ORDER BY max_season_goals) AS rn,
            COUNT(*)  OVER () AS cnt
    FROM    max_season_goals_per_team
)
SELECT  ROUND(AVG(max_season_goals),4) AS median_highest_season_goals
FROM    ordered
WHERE   rn IN ( (cnt + 1) / 2, (cnt + 2) / 2 );