WITH player_totals AS (
    /* 1.  Aggregate each player’s career totals */
    SELECT
        player_id,
        SUM(g)  AS total_games,
        SUM(r)  AS total_runs,
        SUM(h)  AS total_hits,
        SUM(hr) AS total_hrs
    FROM batting
    GROUP BY player_id
),
max_values AS (
    /* 2.  Identify the record‐setting values for each category */
    SELECT
        MAX(total_games) AS max_games,
        MAX(total_runs)  AS max_runs,
        MAX(total_hits)  AS max_hits,
        MAX(total_hrs)   AS max_hrs
    FROM player_totals
),
leaders AS (
    /* 3.  Find the players (there can be ties) who hold those records */
    SELECT 'Games Played' AS stat,
           p.name_given   AS player_name,
           pt.total_games AS value
    FROM player_totals pt
    JOIN max_values mv ON pt.total_games = mv.max_games
    JOIN player p       ON p.player_id   = pt.player_id

    UNION ALL

    SELECT 'Runs'        AS stat,
           p.name_given  AS player_name,
           pt.total_runs AS value
    FROM player_totals pt
    JOIN max_values mv ON pt.total_runs = mv.max_runs
    JOIN player p       ON p.player_id  = pt.player_id

    UNION ALL

    SELECT 'Hits'        AS stat,
           p.name_given  AS player_name,
           pt.total_hits AS value
    FROM player_totals pt
    JOIN max_values mv ON pt.total_hits = mv.max_hits
    JOIN player p       ON p.player_id  = pt.player_id

    UNION ALL

    SELECT 'Home Runs'   AS stat,
           p.name_given  AS player_name,
           pt.total_hrs  AS value
    FROM player_totals pt
    JOIN max_values mv ON pt.total_hrs  = mv.max_hrs
    JOIN player p       ON p.player_id  = pt.player_id
)
SELECT stat, player_name, value
FROM   leaders
ORDER BY stat;