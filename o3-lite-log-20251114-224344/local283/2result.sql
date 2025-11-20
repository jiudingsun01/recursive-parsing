WITH team_points AS (
    /* 1.  One record per team per match with the points earned */
    SELECT 
        league_id,
        season,
        home_team_api_id                AS team_api_id,
        CASE 
            WHEN home_team_goal > away_team_goal THEN 3
            WHEN home_team_goal = away_team_goal THEN 1
            ELSE 0
        END                             AS pts
    FROM "Match"
    
    UNION ALL
    
    SELECT 
        league_id,
        season,
        away_team_api_id                AS team_api_id,
        CASE 
            WHEN away_team_goal > home_team_goal THEN 3
            WHEN away_team_goal = home_team_goal THEN 1
            ELSE 0
        END                             AS pts
    FROM "Match"
), 
season_totals AS (
    /* 2.  Total points per team in every league & season */
    SELECT
        league_id,
        season,
        team_api_id,
        SUM(pts) AS total_points
    FROM team_points
    GROUP BY league_id, season, team_api_id
), 
champions AS (
    /* 3.  Pick the team(s) with most points in each league & season */
    SELECT st.*
    FROM season_totals st
    JOIN (
        SELECT
            league_id,
            season,
            MAX(total_points) AS max_points
        FROM season_totals
        GROUP BY league_id, season
    ) mx
      ON  st.league_id = mx.league_id
      AND st.season    = mx.season
      AND st.total_points = mx.max_points
)
SELECT
    t.team_long_name        AS champion_team,
    l.name                  AS league,
    c.name                  AS country,
    ch.season,
    ch.total_points
FROM champions ch
JOIN Team    t ON t.team_api_id = ch.team_api_id
JOIN League  l ON l.id          = ch.league_id
JOIN Country c ON c.id          = l.country_id
ORDER BY ch.season, league, champion_team;