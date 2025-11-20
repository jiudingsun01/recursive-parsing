WITH match_goals AS (
    /* 1.  Goals each team scored in every match of every season,
          split into home-team and away-team parts               */
    SELECT 
        "home_team_api_id" AS team_id,
        "season",
        SUM("home_team_goal") AS goals
    FROM "Match"
    GROUP BY "home_team_api_id", "season"
    
    UNION ALL
    
    SELECT 
        "away_team_api_id" AS team_id,
        "season",
        SUM("away_team_goal") AS goals
    FROM "Match"
    GROUP BY "away_team_api_id", "season"
),
/* 2.  Total goals per team in each season */
season_totals AS (
    SELECT
        team_id,
        season,
        SUM(goals) AS season_goals
    FROM match_goals
    GROUP BY team_id, season
),
/* 3.  Highest (maximum) season goal total for every team */
team_max_season_goals AS (
    SELECT
        team_id,
        MAX(season_goals) AS max_season_goals
    FROM season_totals
    GROUP BY team_id
),
/* 4.  Order those maxima and label their positions to get the median */
ordered AS (
    SELECT
        max_season_goals,
        ROW_NUMBER() OVER (ORDER BY max_season_goals) AS rn,
        COUNT(*) OVER () AS cnt
    FROM team_max_season_goals
)
/* 5.  Median of the highest season-goal totals across all teams */
SELECT 
    AVG(max_season_goals) AS median_highest_season_goals
FROM
    ordered
WHERE
    rn IN (CAST((cnt + 1) / 2.0 AS INTEGER),   -- lower middle (or exact middle if odd)
           CAST((cnt + 2) / 2.0 AS INTEGER));  -- upper middle (same as lower when odd)