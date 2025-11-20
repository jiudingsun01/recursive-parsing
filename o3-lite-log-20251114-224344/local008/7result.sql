WITH totals AS (
    SELECT 
        player_id,
        SUM(g)   AS total_games,
        SUM(r)   AS total_runs,
        SUM(h)   AS total_hits,
        SUM(hr)  AS total_home_runs
    FROM batting
    GROUP BY player_id
),
max_vals AS (
    SELECT
        MAX(total_games)       AS max_games,
        MAX(total_runs)        AS max_runs,
        MAX(total_hits)        AS max_hits,
        MAX(total_home_runs)   AS max_home_runs
    FROM totals
)
SELECT 'Games Played' AS stat,
       p.name_given   AS given_name,
       t.total_games  AS value
FROM totals t
JOIN max_vals m ON t.total_games = m.max_games
JOIN player p  ON p.player_id   = t.player_id

UNION ALL
SELECT 'Runs'        AS stat,
       p.name_given  AS given_name,
       t.total_runs  AS value
FROM totals t
JOIN max_vals m ON t.total_runs = m.max_runs
JOIN player p  ON p.player_id  = t.player_id

UNION ALL
SELECT 'Hits'        AS stat,
       p.name_given  AS given_name,
       t.total_hits  AS value
FROM totals t
JOIN max_vals m ON t.total_hits = m.max_hits
JOIN player p  ON p.player_id   = t.player_id

UNION ALL
SELECT 'Home Runs'        AS stat,
       p.name_given       AS given_name,
       t.total_home_runs  AS value
FROM totals t
JOIN max_vals m ON t.total_home_runs = m.max_home_runs
JOIN player p  ON p.player_id        = t.player_id

ORDER BY stat;