WITH
-- 1.  Every appearance of a team in a match together with a flag
--    that is 1 when the team won that match, else 0
matches AS (
    SELECT
        "league_id",
        "home_team_api_id" AS team_api_id,
        CASE WHEN "home_team_goal" > "away_team_goal" THEN 1 ELSE 0 END AS win
    FROM "Match"

    UNION ALL

    SELECT
        "league_id",
        "away_team_api_id" AS team_api_id,
        CASE WHEN "away_team_goal" > "home_team_goal" THEN 1 ELSE 0 END AS win
    FROM "Match"
),

-- 2.  Total wins per team in every league
team_wins AS (
    SELECT
        league_id,
        team_api_id,
        SUM(win) AS wins
    FROM matches
    GROUP BY league_id, team_api_id
),

-- 3.  Fewest (minimum) wins registered in each league
min_wins AS (
    SELECT
        league_id,
        MIN(wins) AS min_wins
    FROM team_wins
    GROUP BY league_id
),

-- 4.  Teams that have that minimum; could be more than one per league
worst_teams AS (
    SELECT
        tw.league_id,
        tw.team_api_id,
        tw.wins
    FROM team_wins  AS tw
    JOIN min_wins   AS mw
      ON tw.league_id = mw.league_id
     AND tw.wins     = mw.min_wins
),

-- 5.  Pick one team per league (tie-breaker: lowest team_api_id)
pick_one AS (
    SELECT
        league_id,
        MIN(team_api_id) AS team_api_id          -- tie-breaker
    FROM worst_teams
    GROUP BY league_id
)

-- 6.  Final result with league and team names plus number of wins
SELECT
    l.name         AS league_name,
    t.team_long_name,
    w.wins         AS total_wins
FROM pick_one         p
JOIN worst_teams       w ON w.league_id = p.league_id
                        AND w.team_api_id = p.team_api_id
JOIN League            l ON l.id = w.league_id
JOIN Team              t ON t.team_api_id = w.team_api_id
ORDER BY l.name;