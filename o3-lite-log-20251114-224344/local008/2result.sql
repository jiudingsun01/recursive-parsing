WITH season_stats AS (
    /*  Aggregate each player’s season totals
        (summing over possible multiple stints in the same year) */
    SELECT
        player_id,
        year,
        SUM(g)  AS games_played,
        SUM(r)  AS runs,
        SUM(h)  AS hits,
        SUM(hr) AS home_runs
    FROM batting
    GROUP BY player_id, year
),
max_vals AS (
    /*  Find the record (maximum) value for every requested category */
    SELECT
        MAX(games_played) AS max_games_played,
        MAX(runs)         AS max_runs,
        MAX(hits)         AS max_hits,
        MAX(home_runs)    AS max_home_runs
    FROM season_stats
),
record_holders AS (
    /*  Collect every player-season that matches a record value,
        tagging the statistic involved                          */
    SELECT player_id, 'Games Played' AS stat, games_played AS value
    FROM season_stats, max_vals
    WHERE games_played = max_games_played

    UNION ALL
    SELECT player_id, 'Runs'         AS stat, runs
    FROM season_stats, max_vals
    WHERE runs = max_runs

    UNION ALL
    SELECT player_id, 'Hits'         AS stat, hits
    FROM season_stats, max_vals
    WHERE hits = max_hits

    UNION ALL
    SELECT player_id, 'Home Runs'    AS stat, home_runs
    FROM season_stats, max_vals
    WHERE home_runs = max_home_runs
)
SELECT
    p.name_given AS given_name,
    r.stat,
    r.value
FROM record_holders r
JOIN player p
  ON p.player_id = r.player_id
ORDER BY r.stat, given_name;