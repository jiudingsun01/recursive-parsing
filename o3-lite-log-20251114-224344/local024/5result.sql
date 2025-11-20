WITH player_runs AS (
    -- total runs scored by each player across all matches
    SELECT 
        bb.striker                AS player_id,
        SUM(bs.runs_scored)       AS total_runs
    FROM ball_by_ball  AS bb
    JOIN batsman_scored AS bs
          ON  bb.match_id  = bs.match_id
          AND bb.over_id   = bs.over_id
          AND bb.ball_id   = bs.ball_id
          AND bb.innings_no = bs.innings_no
    GROUP BY bb.striker
),
player_matches AS (
    -- number of matches in which each player appeared
    SELECT
        player_id,
        COUNT(DISTINCT match_id) AS matches_played
    FROM player_match
    GROUP BY player_id
),
player_avg AS (
    -- each player's average runs per match
    SELECT
        pm.player_id,
        COALESCE(pr.total_runs,0) * 1.0 / pm.matches_played AS avg_runs_per_match
    FROM player_matches pm
    LEFT JOIN player_runs pr
           ON pm.player_id = pr.player_id
),
country_avg AS (
    -- average of player averages for every country
    SELECT
        p.country_name,
        AVG(pa.avg_runs_per_match) AS country_batting_avg
    FROM player_avg pa
    JOIN player p
         ON pa.player_id = p.player_id
    GROUP BY p.country_name
)
-- top-5 countries by the above batting average
SELECT
    country_name,
    ROUND(country_batting_avg, 4) AS country_batting_avg
FROM country_avg
ORDER BY country_batting_avg DESC
LIMIT 5;