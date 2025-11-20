WITH points AS (
    /* 1.  Give every team points for each match ----------------------------*/
    SELECT 
        m.season,
        m.league_id,
        m.country_id,
        m.home_team_api_id          AS team_api_id,
        CASE
            WHEN m.home_team_goal  > m.away_team_goal THEN 3   -- home win
            WHEN m.home_team_goal  = m.away_team_goal THEN 1   -- draw
            ELSE 0                                              -- loss
        END                               AS points
    FROM "Match" AS m
    
    UNION ALL
    
    SELECT 
        m.season,
        m.league_id,
        m.country_id,
        m.away_team_api_id          AS team_api_id,
        CASE
            WHEN m.away_team_goal  > m.home_team_goal THEN 3   -- away win
            WHEN m.away_team_goal  = m.home_team_goal THEN 1   -- draw
            ELSE 0                                              -- loss
        END                               AS points
    FROM "Match" AS m
),
/* 2.  Total points per team & season in each league -----------------------*/
team_points AS (
    SELECT
        season,
        league_id,
        country_id,
        team_api_id,
        SUM(points) AS total_points
    FROM points
    GROUP BY season, league_id, country_id, team_api_id
),
/* 3.  Rank teams inside every (season, league) by their points ------------*/
ranked AS (
    SELECT
        season,
        league_id,
        country_id,
        team_api_id,
        total_points,
        RANK() OVER (PARTITION BY season, league_id
                     ORDER BY total_points DESC) AS rk
    FROM team_points
)
/* 4.  Keep the champions (rank = 1) and attach names ----------------------*/
SELECT
    r.season,
    c.name          AS country,
    l.name          AS league,
    t.team_long_name AS champion_team,
    r.total_points  AS points
FROM       ranked  r
JOIN       "Team"      t ON t.team_api_id = r.team_api_id
JOIN       "League"    l ON l.id          = r.league_id
JOIN       "Country"   c ON c.id          = l.country_id
WHERE      r.rk = 1
ORDER BY   r.season,
           c.name,
           l.name,
           r.total_points DESC;