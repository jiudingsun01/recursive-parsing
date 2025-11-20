WITH player_matches AS (
    -- every match a player has appeared in
    SELECT DISTINCT
           player_id,
           match_id
    FROM player_match
),
runs_per_player_match AS (
    -- runs scored by every player in every match (only when he/she faced a ball)
    SELECT
        bb.match_id,
        bb.striker AS player_id,
        SUM(bs.runs_scored) AS runs_scored
    FROM ball_by_ball  bb
    JOIN batsman_scored bs
         ON  bb.match_id   = bs.match_id
         AND bb.over_id    = bs.over_id
         AND bb.ball_id    = bs.ball_id
         AND bb.innings_no = bs.innings_no
    GROUP BY
        bb.match_id,
        bb.striker
),
player_match_runs AS (
    -- add the matches where the player batted-zero (didn’t face a ball)
    SELECT
        pm.player_id,
        pm.match_id,
        COALESCE(r.runs_scored,0) AS runs_in_match
    FROM player_matches pm
    LEFT JOIN runs_per_player_match r
           ON pm.player_id = r.player_id
          AND pm.match_id  = r.match_id
),
player_avg AS (
    -- average runs per match for every player
    SELECT
        player_id,
        CAST(SUM(runs_in_match) AS FLOAT)/COUNT(*) AS avg_runs_per_match
    FROM player_match_runs
    GROUP BY player_id
),
country_avg AS (
    -- average of the above player averages for each country
    SELECT
        p.country_name,
        CAST(SUM(pa.avg_runs_per_match) AS FLOAT)/COUNT(*) AS country_batting_avg
    FROM player_avg pa
    JOIN player p
         ON p.player_id = pa.player_id
    GROUP BY p.country_name
)
SELECT
    country_name,
    ROUND(country_batting_avg,4) AS country_batting_avg
FROM country_avg
ORDER BY country_batting_avg DESC
LIMIT 5;