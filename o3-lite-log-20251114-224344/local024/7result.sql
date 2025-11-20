WITH player_matches AS (
    /* total matches each player appeared in */
    SELECT 
        player_id, 
        COUNT(DISTINCT match_id) AS matches_played
    FROM player_match
    GROUP BY player_id
),
player_runs AS (
    /* total runs each player scored over all matches */
    SELECT 
        b.striker AS player_id,
        SUM(bs.runs_scored) AS total_runs
    FROM ball_by_ball AS b
    JOIN batsman_scored AS bs
      ON  b.match_id  = bs.match_id
      AND b.over_id   = bs.over_id
      AND b.ball_id   = bs.ball_id
      AND b.innings_no = bs.innings_no
    GROUP BY b.striker
),
player_avg AS (
    /* individual batting average (runs per match) for every player */
    SELECT 
        pm.player_id,
        COALESCE(pr.total_runs, 0) * 1.0 / pm.matches_played AS avg_runs
    FROM player_matches AS pm
    LEFT JOIN player_runs AS pr
           ON pm.player_id = pr.player_id
),
country_avg AS (
    /* average of players' averages for each country */
    SELECT 
        p.country_name,
        AVG(pa.avg_runs) AS country_batting_average
    FROM player_avg AS pa
    JOIN player AS p
         ON pa.player_id = p.player_id
    GROUP BY p.country_name
)
SELECT 
    country_name,
    ROUND(country_batting_average, 4) AS country_batting_average
FROM country_avg
ORDER BY country_batting_average DESC
LIMIT 5;