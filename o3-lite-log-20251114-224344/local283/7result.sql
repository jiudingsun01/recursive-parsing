WITH per_team_points AS (
    /* 1. Give every team the corresponding points for each match */
    SELECT 
        season,
        league_id,
        home_team_api_id AS team_api_id,
        CASE 
            WHEN home_team_goal > away_team_goal THEN 3
            WHEN home_team_goal = away_team_goal THEN 1
            ELSE 0
        END AS points
    FROM Match
    
    UNION ALL
    
    SELECT
        season,
        league_id,
        away_team_api_id AS team_api_id,
        CASE 
            WHEN away_team_goal > home_team_goal THEN 3
            WHEN away_team_goal = home_team_goal THEN 1
            ELSE 0
        END AS points
    FROM Match
),
points_by_team AS (
    /* 2. Total points each team collected in a given league-season */
    SELECT
        season,
        league_id,
        team_api_id,
        SUM(points) AS total_points
    FROM per_team_points
    GROUP BY season, league_id, team_api_id
),
max_points AS (
    /* 3. Best points total in every league-season */
    SELECT
        season,
        league_id,
        MAX(total_points) AS max_points
    FROM points_by_team
    GROUP BY season, league_id
),
champions AS (
    /* 4. Teams that achieved that best total (handles ties, if any) */
    SELECT 
        p.season,
        p.league_id,
        p.team_api_id,
        p.total_points
    FROM points_by_team p
    JOIN max_points m
      ON  p.season = m.season
      AND p.league_id = m.league_id
      AND p.total_points = m.max_points
)
SELECT
    c.season,
    t.team_long_name      AS champion_team,
    l.name                AS league,
    co.name               AS country,
    c.total_points
FROM champions c
JOIN Team    t  ON t.team_api_id = c.team_api_id
JOIN League  l  ON l.id          = c.league_id
JOIN Country co ON co.id         = l.country_id
ORDER BY c.season,
         league,
         champion_team;