WITH season_team_goals AS (
    /* collect every goal scored, tagged by season and team */
    SELECT "season",
           "home_team_api_id" AS team_id,
           "home_team_goal"    AS goals
    FROM   "Match"
    UNION ALL
    SELECT "season",
           "away_team_api_id",
           "away_team_goal"
    FROM   "Match"
),                     -- one row per (match-side)
season_totals AS (
    /* total goals a team scored in a given season */
    SELECT   team_id,
             season,
             SUM(goals) AS season_goals
    FROM     season_team_goals
    GROUP BY team_id, season
),
team_peaks AS (
    /* the best (highest) season for every team */
    SELECT   team_id,
             MAX(season_goals) AS max_season_goals
    FROM     season_totals
    GROUP BY team_id
),
ordered AS (
    /* order those peak values and number them */
    SELECT  max_season_goals,
            ROW_NUMBER() OVER (ORDER BY max_season_goals)           AS rn,
            COUNT(*)    OVER ()                                     AS n
    FROM    team_peaks
)
SELECT AVG(max_season_goals) AS median_highest_season_goals
FROM   ordered
WHERE  rn IN ( (n + 1) / 2,       -- lower middle (or the middle itself if n is odd)
               (n + 2) / 2 );     -- upper middle (same as lower when n is odd)