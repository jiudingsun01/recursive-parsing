WITH player_runs_per_match AS (
    /* Runs scored by each player in every match */
    SELECT
        bb.striker       AS player_id,
        bb.match_id,
        SUM(bs.runs_scored) AS runs_in_match
    FROM ball_by_ball AS bb
    JOIN batsman_scored AS bs
      ON bb.match_id = bs.match_id
     AND bb.over_id  = bs.over_id
     AND bb.ball_id  = bs.ball_id
    GROUP BY bb.striker, bb.match_id
),
player_average AS (
    /* Average runs per match for each player */
    SELECT
        player_id,
        AVG(runs_in_match) AS avg_runs_per_match
    FROM player_runs_per_match
    GROUP BY player_id
),
country_average AS (
    /* Average of player-averages for each country */
    SELECT
        p.country_name,
        AVG(pa.avg_runs_per_match) AS country_batting_avg
    FROM player_average AS pa
    JOIN player AS p
      ON pa.player_id = p.player_id
    GROUP BY p.country_name
)
SELECT
    country_name,
    ROUND(country_batting_avg, 4) AS country_batting_avg
FROM country_average
ORDER BY country_batting_avg DESC
LIMIT 5;