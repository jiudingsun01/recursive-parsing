WITH
-- every team that has ever appeared in a match of a league
all_teams AS (
    SELECT league_id, home_team_api_id AS team_api_id
    FROM   Match
    UNION
    SELECT league_id, away_team_api_id
    FROM   Match
),

-- wins when playing at home / away
wins_raw AS (
    SELECT league_id,
           home_team_api_id AS team_api_id,
           COUNT(*) AS w
    FROM   Match
    WHERE  home_team_goal > away_team_goal
    GROUP  BY league_id, home_team_api_id

    UNION ALL

    SELECT league_id,
           away_team_api_id,
           COUNT(*) AS w
    FROM   Match
    WHERE  away_team_goal > home_team_goal
    GROUP  BY league_id, away_team_api_id
),

-- total wins per team in every league (include teams with 0 wins)
wins_per_team AS (
    SELECT  a.league_id,
            a.team_api_id,
            COALESCE(SUM(w.w),0) AS total_wins
    FROM    all_teams a
    LEFT    JOIN wins_raw w
           ON  w.league_id   = a.league_id
           AND w.team_api_id = a.team_api_id
    GROUP   BY a.league_id, a.team_api_id
),

-- minimal number of wins inside each league
min_wins AS (
    SELECT league_id,
           MIN(total_wins) AS fewest_wins
    FROM   wins_per_team
    GROUP  BY league_id
),

-- keep only the teams that have that minimal win count
fewest_teams AS (
    SELECT w.league_id,
           w.team_api_id,
           w.total_wins
    FROM   wins_per_team w
    JOIN   min_wins m
      ON   m.league_id   = w.league_id
     AND   m.fewest_wins = w.total_wins
),

-- if several teams tie, pick the one with smallest team_api_id
one_team_per_league AS (
    SELECT league_id,
           MIN(team_api_id) AS team_api_id   -- deterministic single choice
    FROM   fewest_teams
    GROUP  BY league_id
)

SELECT  l.name              AS league_name,
        t.team_long_name    AS team_name,
        f.total_wins        AS wins
FROM    one_team_per_league  ot
JOIN    fewest_teams         f   ON f.league_id = ot.league_id
                                 AND f.team_api_id = ot.team_api_id
JOIN    League               l   ON l.id = f.league_id
JOIN    Team                 t   ON t.team_api_id = f.team_api_id
ORDER BY l.name;