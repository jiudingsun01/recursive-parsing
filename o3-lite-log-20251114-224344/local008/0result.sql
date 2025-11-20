WITH career_totals AS (
    SELECT
        player_id,
        SUM(g)  AS games_played,
        SUM(r)  AS runs,
        SUM(h)  AS hits,
        SUM(hr) AS home_runs
    FROM batting
    GROUP BY player_id
),
max_values AS (
    SELECT
        MAX(games_played) AS max_games,
        MAX(runs)         AS max_runs,
        MAX(hits)         AS max_hits,
        MAX(home_runs)    AS max_home_runs
    FROM career_totals
),
leaders AS (
    SELECT player_id, 'Games Played' AS stat, games_played AS value
    FROM career_totals, max_values
    WHERE games_played = max_games
    UNION ALL
    SELECT player_id, 'Runs' AS stat, runs AS value
    FROM career_totals, max_values
    WHERE runs = max_runs
    UNION ALL
    SELECT player_id, 'Hits' AS stat, hits AS value
    FROM career_totals, max_values
    WHERE hits = max_hits
    UNION ALL
    SELECT player_id, 'Home Runs' AS stat, home_runs AS value
    FROM career_totals, max_values
    WHERE home_runs = max_home_runs
)
SELECT
    p.name_given AS player_given_name,
    l.stat,
    l.value
FROM leaders l
JOIN player p ON p.player_id = l.player_id
ORDER BY l.stat;