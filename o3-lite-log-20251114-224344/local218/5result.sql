WITH goals_per_match AS (
    SELECT "season",
           "home_team_api_id"        AS team_id,
           "home_team_goal"          AS goals
    FROM   "Match"
    UNION ALL
    SELECT "season",
           "away_team_api_id"        AS team_id,
           "away_team_goal"          AS goals
    FROM   "Match"
),
team_season_goals AS (
    SELECT team_id,
           season,
           SUM(goals)                AS season_goals
    FROM   goals_per_match
    GROUP BY team_id, season
),
highest_season_goals AS (
    SELECT team_id,
           MAX(season_goals)         AS highest_goals
    FROM   team_season_goals
    GROUP BY team_id
),
ordered AS (
    SELECT highest_goals,
           ROW_NUMBER() OVER (ORDER BY highest_goals) AS rn,
           COUNT(*)  OVER ()                           AS cnt
    FROM   highest_season_goals
)
SELECT ROUND(AVG(highest_goals), 4) AS median_highest_season_goals
FROM   ordered
WHERE  rn IN ( (cnt + 1) / 2, (cnt + 2) / 2 );