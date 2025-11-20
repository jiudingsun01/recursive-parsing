WITH match_points AS (
    /* 1.  Give every team in every match the points it earned              */
    /*     3 for win, 1 for draw, 0 for loss – home side                    */
    SELECT
        "season",
        "league_id",
        "country_id",
        "home_team_api_id"          AS team_api_id,
        CASE
            WHEN "home_team_goal"  > "away_team_goal" THEN 3
            WHEN "home_team_goal"  = "away_team_goal" THEN 1
            ELSE 0
        END                         AS pts
    FROM   "Match"
    WHERE  "home_team_goal" IS NOT NULL
           AND "away_team_goal" IS NOT NULL
    
    UNION ALL
    
    /*     …and away side                                                   */
    SELECT
        "season",
        "league_id",
        "country_id",
        "away_team_api_id"          AS team_api_id,
        CASE
            WHEN "away_team_goal"  > "home_team_goal" THEN 3
            WHEN "away_team_goal"  = "home_team_goal" THEN 1
            ELSE 0
        END                         AS pts
    FROM   "Match"
    WHERE  "home_team_goal" IS NOT NULL
           AND "away_team_goal" IS NOT NULL
),
season_team_points AS (
    /* 2.  Total points per team in each season (across all leagues)        */
    SELECT
        season,
        league_id,
        country_id,
        team_api_id,
        SUM(pts) AS total_points
    FROM   match_points
    GROUP BY season, league_id, country_id, team_api_id
),
season_max AS (
    /* 3.  For every season find the highest points achieved by any team    */
    SELECT
        season,
        MAX(total_points) AS max_points
    FROM   season_team_points
    GROUP BY season
)
SELECT
    stp.season,
    tm.team_long_name                AS champion_team,
    lg.name                          AS league,
    ct.name                          AS country,
    stp.total_points                 AS points
FROM        season_team_points stp
JOIN        season_max         sm  ON  sm.season = stp.season
                                     AND sm.max_points = stp.total_points
JOIN        Team               tm  ON  tm.team_api_id = stp.team_api_id
JOIN        League             lg  ON  lg.id          = stp.league_id
JOIN        Country            ct  ON  ct.id          = lg.country_id
ORDER BY    stp.season;