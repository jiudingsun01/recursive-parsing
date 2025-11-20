WITH match_wins AS (
    /* every win, split into home-side and away-side rows */
    SELECT
        "league_id",
        "home_team_api_id"   AS team_api_id,
        COUNT(*)             AS wins
    FROM "Match"
    WHERE "home_team_goal" > "away_team_goal"
    GROUP BY "league_id", "home_team_api_id"

    UNION ALL

    SELECT
        "league_id",
        "away_team_api_id"   AS team_api_id,
        COUNT(*)             AS wins
    FROM "Match"
    WHERE "away_team_goal" > "home_team_goal"
    GROUP BY "league_id", "away_team_api_id"
),
wins_per_team AS (
    /* total wins per team within each league */
    SELECT
        "league_id",
        team_api_id,
        SUM(wins) AS total_wins
    FROM match_wins
    GROUP BY "league_id", team_api_id
),
teams_in_league AS (
    /* every team that has ever played in the league (home or away) */
    SELECT "league_id", "home_team_api_id" AS team_api_id
    FROM "Match"
    UNION
    SELECT "league_id", "away_team_api_id"
    FROM "Match"
),
all_teams_wins AS (
    /* attach win counts – 0 if none */
    SELECT
        t."league_id",
        t.team_api_id,
        COALESCE(w.total_wins, 0) AS total_wins
    FROM teams_in_league t
    LEFT JOIN wins_per_team w
           ON w."league_id" = t."league_id"
          AND w.team_api_id = t.team_api_id
),
min_wins_per_league AS (
    /* least wins inside each league */
    SELECT
        "league_id",
        MIN(total_wins) AS min_wins
    FROM all_teams_wins
    GROUP BY "league_id"
)
SELECT
    lg."name"            AS league_name,
    tm."team_long_name"  AS team_name,
    atw.total_wins       AS wins
FROM all_teams_wins      atw
JOIN min_wins_per_league mw
      ON mw."league_id" = atw."league_id"
     AND mw.min_wins    = atw.total_wins
JOIN "Team"   tm ON tm."team_api_id" = atw.team_api_id
JOIN "League" lg ON lg."id"          = atw."league_id"
WHERE atw.team_api_id = (
        /* tie-breaker: smallest team_api_id among those with min wins */
        SELECT MIN(team_api_id)
        FROM all_teams_wins x
        WHERE x."league_id" = atw."league_id"
          AND x.total_wins  = mw.min_wins
      )
ORDER BY lg."name";