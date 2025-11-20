WITH 
-- points gained by the home team in every match
home_points AS (
    SELECT  season,
            league_id,
            home_team_api_id AS team_api_id,
            CASE 
                WHEN home_team_goal  > away_team_goal THEN 3
                WHEN home_team_goal  = away_team_goal THEN 1
                ELSE 0
            END AS pts
    FROM    Match
),

-- points gained by the away team in every match
away_points AS (
    SELECT  season,
            league_id,
            away_team_api_id AS team_api_id,
            CASE 
                WHEN away_team_goal  > home_team_goal THEN 3
                WHEN away_team_goal  = home_team_goal THEN 1
                ELSE 0
            END AS pts
    FROM    Match
),

-- union of home and away points
all_points AS (
    SELECT * FROM home_points
    UNION ALL
    SELECT * FROM away_points
),

-- total points each team collected in every league-season
team_season_points AS (
    SELECT  season,
            league_id,
            team_api_id,
            SUM(pts) AS total_points
    FROM    all_points
    GROUP BY season, league_id, team_api_id
),

-- best (maximum) points tally in every league-season
max_points AS (
    SELECT  season,
            league_id,
            MAX(total_points) AS max_pts
    FROM    team_season_points
    GROUP BY season, league_id
)

-- pick the team(s) that achieved the maximum and attach names
SELECT  t.team_long_name           AS team_name,
        l.name                     AS league_name,
        c.name                     AS country_name,
        tsp.season,
        tsp.total_points
FROM        team_season_points tsp
JOIN        max_points     mp  ON  tsp.season     = mp.season
                                AND tsp.league_id = mp.league_id
                                AND tsp.total_points = mp.max_pts
JOIN        Team           t   ON  t.team_api_id  = tsp.team_api_id
JOIN        League         l   ON  l.id           = tsp.league_id
JOIN        Country        c   ON  c.id           = l.country_id
ORDER BY    tsp.season,
            l.name,
            t.team_long_name;