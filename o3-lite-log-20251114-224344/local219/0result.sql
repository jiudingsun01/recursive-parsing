WITH
-- every (league, team) pair that ever appeared in a match
teams_in_league AS (
    SELECT "league_id",
           "home_team_api_id" AS team_api_id
    FROM   "Match"
    UNION
    SELECT "league_id",
           "away_team_api_id"
    FROM   "Match"
),

-- wins gathered separately for home–side winners …
home_wins AS (
    SELECT "league_id",
           "home_team_api_id" AS team_api_id,
           COUNT(*) AS wins
    FROM   "Match"
    WHERE  "home_team_goal" IS NOT NULL
      AND  "away_team_goal" IS NOT NULL
      AND  "home_team_goal" > "away_team_goal"
    GROUP  BY "league_id", "home_team_api_id"
),

-- … and for away–side winners, then united
away_wins AS (
    SELECT "league_id",
           "away_team_api_id" AS team_api_id,
           COUNT(*) AS wins
    FROM   "Match"
    WHERE  "home_team_goal" IS NOT NULL
      AND  "away_team_goal" IS NOT NULL
      AND  "away_team_goal" > "home_team_goal"
    GROUP  BY "league_id", "away_team_api_id"
),

-- total wins per (league, team)
wins_per_team AS (
    SELECT "league_id",
           "team_api_id",
           SUM(wins) AS wins
    FROM (
        SELECT * FROM home_wins
        UNION ALL
        SELECT * FROM away_wins
    )
    GROUP BY "league_id", "team_api_id"
),

-- attach teams that have zero wins
all_teams_wins AS (
    SELECT  t."league_id",
            t."team_api_id",
            COALESCE(w.wins, 0) AS wins
    FROM    teams_in_league t
    LEFT JOIN wins_per_team w
           ON w."league_id" = t."league_id"
          AND w."team_api_id" = t."team_api_id"
),

-- minimum wins in every league
min_wins AS (
    SELECT  "league_id",
            MIN(wins) AS min_wins
    FROM    all_teams_wins
    GROUP BY "league_id"
),

-- teams that reach that minimum
fewest_wins_teams AS (
    SELECT  a."league_id",
            a."team_api_id",
            a.wins
    FROM    all_teams_wins a
    JOIN    min_wins m
         ON a."league_id" = m."league_id"
        AND a.wins        = m.min_wins
),

-- if several teams tie, keep the one with the smallest team_api_id
chosen_team AS (
    SELECT  f."league_id",
            MIN(f."team_api_id") AS team_api_id
    FROM    fewest_wins_teams f
    GROUP BY f."league_id"
)

SELECT  lg."name"               AS league_name,
        tm."team_long_name"     AS team_name,
        f.wins                  AS total_wins
FROM    chosen_team ct
JOIN    fewest_wins_teams f
      ON f."league_id"  = ct."league_id"
     AND f."team_api_id" = ct."team_api_id"
JOIN    "League" lg
      ON lg."id" = f."league_id"
JOIN    "Team"   tm
      ON tm."team_api_id" = f."team_api_id"
ORDER BY lg."name";