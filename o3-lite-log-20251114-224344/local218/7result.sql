WITH all_team_goals AS (
    /* 1.  Goals scored by every team in every match, split into home and away parts */
    SELECT 
        "home_team_api_id" AS team_id,
        "season",
        "home_team_goal"  AS goals
    FROM "Match"
    
    UNION ALL
    
    SELECT 
        "away_team_api_id" AS team_id,
        "season",
        "away_team_goal"   AS goals
    FROM "Match"
),
season_team_goals AS (
    /* 2.  Total goals each team scored in each season */
    SELECT
        team_id,
        season,
        SUM(goals) AS season_goals
    FROM all_team_goals
    GROUP BY team_id, season
),
team_max_season AS (
    /* 3.  Highest (maximum) season-goal total for every team */
    SELECT
        team_id,
        MAX(season_goals) AS highest_season_goals
    FROM season_team_goals
    GROUP BY team_id
),
ordered AS (
    /* 4.  Order those maxima and assign row numbers, keeping total count */
    SELECT
        highest_season_goals,
        ROW_NUMBER() OVER (ORDER BY highest_season_goals)          AS rn,
        COUNT(*)       OVER ()                                     AS cnt
    FROM team_max_season
),
median_rows AS (
    /* 5.  Pick the middle one (or two) rows needed for the median */
    SELECT highest_season_goals
    FROM   ordered
    WHERE  rn = CAST( (cnt + 1) / 2 AS INTEGER )          -- lower middle (or middle if odd)
       OR  rn = CAST( (cnt + 2) / 2 AS INTEGER )          -- upper middle (same as above if odd)
)
SELECT 
    ROUND(AVG(highest_season_goals), 4) AS median_highest_season_goals
FROM   median_rows;