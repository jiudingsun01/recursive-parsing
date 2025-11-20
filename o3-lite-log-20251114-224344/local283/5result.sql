WITH match_points AS (
    /* 1. Give every team the points it earned in each match               */
    /*    (3 for win, 1 for draw, 0 for loss)                              */
    SELECT 
        m.season,
        m.league_id,
        m.country_id,
        m.home_team_api_id AS team_api_id,
        CASE 
            WHEN m.home_team_goal  > m.away_team_goal THEN 3
            WHEN m.home_team_goal  = m.away_team_goal THEN 1
            ELSE 0
        END AS points
    FROM "Match" m
    
    UNION ALL
    
    SELECT 
        m.season,
        m.league_id,
        m.country_id,
        m.away_team_api_id AS team_api_id,
        CASE 
            WHEN m.away_team_goal  > m.home_team_goal THEN 3
            WHEN m.away_team_goal  = m.home_team_goal THEN 1
            ELSE 0
        END AS points
    FROM "Match" m
), 

team_season_points AS (
    /* 2. Aggregate points by team within each season & league (country)   */
    SELECT
        season,
        league_id,
        country_id,
        team_api_id,
        SUM(points) AS total_points
    FROM match_points
    GROUP BY season, league_id, country_id, team_api_id
), 

max_points AS (
    /* 3. Find the maximum points in every season–league–country grouping  */
    SELECT
        season,
        league_id,
        country_id,
        MAX(total_points) AS max_points
    FROM team_season_points
    GROUP BY season, league_id, country_id
), 

champions AS (
    /* 4. Keep only the team(s) that reached that maximum                  */
    SELECT 
        tsp.season,
        tsp.league_id,
        tsp.country_id,
        tsp.team_api_id,
        tsp.total_points
    FROM team_season_points tsp
    JOIN max_points mp
      ON  tsp.season      = mp.season
      AND tsp.league_id   = mp.league_id
      AND tsp.country_id  = mp.country_id
      AND tsp.total_points = mp.max_points
)

/* 5. Attach descriptive names and return the champions list              */
SELECT
    ch.season,
    t.team_long_name  AS team_name,
    l.name            AS league_name,
    c.name            AS country_name,
    ch.total_points
FROM champions ch
JOIN "Team"    t ON t.team_api_id = ch.team_api_id
JOIN "League"  l ON l.id          = ch.league_id
JOIN "Country" c ON c.id          = ch.country_id
ORDER BY 
    ch.season,
    c.name,
    l.name,
    t.team_long_name;