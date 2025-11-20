WITH match_results AS (
    /* one row per team per match indicating if that team won */
    SELECT
        "league_id",
        "home_team_api_id"          AS team_api_id,
        CASE WHEN "home_team_goal" > "away_team_goal" THEN 1 ELSE 0 END AS win
    FROM Match
    WHERE "home_team_goal" IS NOT NULL
      AND "away_team_goal" IS NOT NULL
    
    UNION ALL
    
    SELECT
        "league_id",
        "away_team_api_id"          AS team_api_id,
        CASE WHEN "away_team_goal" > "home_team_goal" THEN 1 ELSE 0 END AS win
    FROM Match
    WHERE "home_team_goal" IS NOT NULL
      AND "away_team_goal" IS NOT NULL
),
team_wins AS (
    /* total wins for every team in each league (zero-win teams included) */
    SELECT
        league_id,
        team_api_id,
        SUM(win) AS wins
    FROM match_results
    GROUP BY league_id, team_api_id
),
ranked AS (
    /* rank teams inside each league by fewest wins, tie-broken by smallest id */
    SELECT
        league_id,
        team_api_id,
        wins,
        ROW_NUMBER() OVER (PARTITION BY league_id
                           ORDER BY wins ASC, team_api_id ASC) AS rn
    FROM team_wins
)
SELECT
    l.name           AS league_name,
    t.team_long_name AS team_name,
    r.wins           AS total_wins
FROM ranked r
JOIN League l ON l.id = r.league_id
JOIN Team   t ON t.team_api_id = r.team_api_id
WHERE r.rn = 1               -- keep only the single team with fewest wins in each league
ORDER BY l.name;