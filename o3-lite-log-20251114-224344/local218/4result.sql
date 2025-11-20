WITH season_goals AS (
    /* goals each team scores in every season (home and away separated) */
    SELECT "home_team_api_id" AS team_id,
           "season",
           SUM("home_team_goal") AS goals
    FROM "Match"
    GROUP BY "home_team_api_id", "season"
    
    UNION ALL
    
    SELECT "away_team_api_id" AS team_id,
           "season",
           SUM("away_team_goal") AS goals
    FROM "Match"
    GROUP BY "away_team_api_id", "season"
),
team_season_totals AS (
    /* total goals per team per season (home + away combined) */
    SELECT team_id,
           season,
           SUM(goals) AS season_goals
    FROM season_goals
    GROUP BY team_id, season
),
team_max AS (
    /* highest-scoring season for every team */
    SELECT team_id,
           MAX(season_goals) AS max_goals
    FROM team_season_totals
    GROUP BY team_id
),
ordered AS (
    /* rank the peak-season goal tallies so we can pick the middle value(s) */
    SELECT max_goals,
           ROW_NUMBER() OVER (ORDER BY max_goals) AS rn,
           COUNT(*)     OVER ()                    AS cnt
    FROM team_max
)
SELECT ROUND(AVG(max_goals), 4) AS median_peak_season_goals
FROM ordered
WHERE rn IN ( (cnt + 1) / 2,      -- lower middle (or exact middle if odd)
             (cnt + 2) / 2 );     -- upper middle (same as lower when count is odd)