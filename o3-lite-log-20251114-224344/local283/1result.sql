WITH points AS (
    /* 1.  Assign points for every team in every match */
    SELECT 
        league_id,
        season,
        home_team_api_id      AS team_id,
        CASE 
            WHEN home_team_goal > away_team_goal THEN 3
            WHEN home_team_goal = away_team_goal THEN 1
            ELSE 0
        END                   AS points
    FROM Match
    
    UNION ALL
    
    SELECT
        league_id,
        season,
        away_team_api_id,
        CASE 
            WHEN away_team_goal > home_team_goal THEN 3
            WHEN away_team_goal = home_team_goal THEN 1
            ELSE 0
        END
    FROM Match
),
team_points AS (
    /* 2.  Total points per team per (league, season) */
    SELECT
        league_id,
        season,
        team_id,
        SUM(points) AS total_points
    FROM points
    GROUP BY league_id, season, team_id
),
max_points AS (
    /* 3.  Highest points achieved in each (league, season) */
    SELECT
        league_id,
        season,
        MAX(total_points) AS max_points
    FROM team_points
    GROUP BY league_id, season
),
champions AS (
    /* 4.  Teams matching the maximum (may be >1 if tied) */
    SELECT
        tp.league_id,
        tp.season,
        tp.team_id,
        tp.total_points
    FROM team_points tp
    JOIN max_points mp
      ON tp.league_id = mp.league_id
     AND tp.season    = mp.season
     AND tp.total_points = mp.max_points
)
SELECT
    t.team_long_name  AS team_name,
    l.name            AS league_name,
    c.name            AS country_name,
    ch.total_points
FROM champions ch
JOIN Team    t ON ch.team_id  = t.team_api_id
JOIN League  l ON ch.league_id = l.id
JOIN Country c ON l.country_id = c.id
ORDER BY
    ch.season,
    country_name,
    league_name,
    team_name;