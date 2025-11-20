WITH teams_in_league AS (          -- every (league , team) that ever played a match
    SELECT DISTINCT league_id ,
           home_team_api_id AS team_api_id
    FROM   "Match"
    UNION
    SELECT DISTINCT league_id ,
           away_team_api_id
    FROM   "Match"
),

home_wins AS (                     -- wins achieved while playing at home
    SELECT  league_id ,
            home_team_api_id  AS team_api_id ,
            COUNT(*)          AS wins
    FROM    "Match"
    WHERE   home_team_goal > away_team_goal
    GROUP BY league_id , home_team_api_id
),

away_wins AS (                     -- wins achieved while playing away
    SELECT  league_id ,
            away_team_api_id  AS team_api_id ,
            COUNT(*)          AS wins
    FROM    "Match"
    WHERE   away_team_goal > home_team_goal
    GROUP BY league_id , away_team_api_id
),

wins_per_team AS (                 -- total wins (home + away) for every team in a league
    SELECT  t.league_id ,
            t.team_api_id ,
            COALESCE(h.wins ,0) + COALESCE(a.wins ,0) AS total_wins
    FROM    teams_in_league t
    LEFT JOIN home_wins h
           ON h.league_id = t.league_id
          AND h.team_api_id = t.team_api_id
    LEFT JOIN away_wins a
           ON a.league_id = t.league_id
          AND a.team_api_id = t.team_api_id
),

min_wins AS (                      -- fewest wins recorded in every league
    SELECT  league_id ,
            MIN(total_wins) AS min_wins
    FROM    wins_per_team
    GROUP BY league_id
),

fewest_win_team AS (               -- keep only teams that have that minimum; break ties by lowest team_api_id
    SELECT w.league_id ,
           MIN(w.team_api_id) AS team_api_id      -- choose one team if several tie
    FROM   wins_per_team w
    JOIN   min_wins m
      ON   m.league_id = w.league_id
     AND   m.min_wins   = w.total_wins
    GROUP BY w.league_id
)

SELECT  lg.name  AS league_name ,
        tm.team_long_name AS team_name ,
        wp.total_wins
FROM    fewest_win_team f
JOIN    wins_per_team  wp ON wp.league_id = f.league_id
                         AND wp.team_api_id = f.team_api_id
JOIN    League          lg ON lg.id = f.league_id
JOIN    Team            tm ON tm.team_api_id = f.team_api_id
ORDER BY lg.name;