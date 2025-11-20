WITH player_runs AS (
    -- total runs scored by each player
    SELECT  b.striker AS player_id,
            SUM(bs.runs_scored) AS total_runs
    FROM    ball_by_ball AS b
    JOIN    batsman_scored AS bs
           ON  b.match_id  = bs.match_id
           AND b.over_id   = bs.over_id
           AND b.ball_id   = bs.ball_id
           AND b.innings_no= bs.innings_no
    GROUP BY b.striker
),
player_matches AS (
    -- number of matches each player appeared in
    SELECT  player_id,
            COUNT(DISTINCT match_id) AS matches_played
    FROM    player_match
    GROUP BY player_id
),
player_avg AS (
    -- each player's average runs per match
    SELECT  pm.player_id,
            COALESCE(pr.total_runs,0) AS total_runs,
            pm.matches_played,
            (COALESCE(pr.total_runs,0) * 1.0) / pm.matches_played AS avg_runs_per_match
    FROM    player_matches pm
    LEFT JOIN player_runs pr
           ON pm.player_id = pr.player_id
    WHERE   pm.matches_played > 0
),
country_avg AS (
    -- average of player averages for each country
    SELECT  p.country_name,
            AVG(pa.avg_runs_per_match) AS country_batting_avg
    FROM    player_avg pa
    JOIN    player p
           ON pa.player_id = p.player_id
    GROUP BY p.country_name
)
SELECT  country_name,
        ROUND(country_batting_avg,4) AS country_batting_avg
FROM    country_avg
ORDER BY country_batting_avg DESC
LIMIT   5;