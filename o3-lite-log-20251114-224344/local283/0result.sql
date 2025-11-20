WITH match_points AS (
    /* Assign points to every team in every match (3 win, 1 draw, 0 loss) */
    SELECT 
        season,
        league_id,
        home_team_api_id  AS team_api_id,
        CASE 
            WHEN home_team_goal  > away_team_goal THEN 3
            WHEN home_team_goal  = away_team_goal THEN 1
            ELSE 0
        END               AS points
    FROM Match
    
    UNION ALL
    
    SELECT 
        season,
        league_id,
        away_team_api_id  AS team_api_id,
        CASE 
            WHEN away_team_goal  > home_team_goal THEN 3
            WHEN away_team_goal  = home_team_goal THEN 1
            ELSE 0
        END               AS points
    FROM Match
),
/* Total points each team collected per season within each league */
season_team_points AS (
    SELECT
        season,
        league_id,
        team_api_id,
        SUM(points) AS total_points
    FROM match_points
    GROUP BY season, league_id, team_api_id
),
/* Find the maximum points in every (season, league) pair */
max_points AS (
    SELECT
        season,
        league_id,
        MAX(total_points) AS max_pts
    FROM season_team_points
    GROUP BY season, league_id
),
/* Keep only the teams that reached that maximum (= champions) */
champions AS (
    SELECT
        stp.season,
        stp.league_id,
        stp.team_api_id,
        stp.total_points
    FROM season_team_points AS stp
    JOIN max_points AS mp
      ON  stp.season     = mp.season
      AND stp.league_id  = mp.league_id
      AND stp.total_points = mp.max_pts
)
/* Return required information */
SELECT
    c.season                              AS season,
    t.team_long_name                      AS team_name,
    l.name                                AS league,
    cn.name                               AS country,
    c.total_points
FROM champions c
JOIN Team    t  ON t.team_api_id = c.team_api_id
JOIN League  l  ON l.id          = c.league_id
JOIN Country cn ON cn.id         = l.country_id
ORDER BY c.season,
         l.name,
         t.team_long_name;