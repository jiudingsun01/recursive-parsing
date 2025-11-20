WITH ball_runs AS (
    -- runs scored by every striker on each ball
    SELECT 
        bb.striker          AS player_id,
        bb.match_id,
        bs.runs_scored
    FROM ball_by_ball AS bb
    JOIN batsman_scored AS bs
      ON bb.match_id  = bs.match_id
     AND bb.over_id   = bs.over_id
     AND bb.ball_id   = bs.ball_id
     AND bb.innings_no= bs.innings_no
),
player_match_runs AS (
    -- total runs each player scored in every match
    SELECT
        player_id,
        match_id,
        SUM(runs_scored) AS match_runs
    FROM ball_runs
    GROUP BY player_id, match_id
),
qualified_players AS (
    -- players who scored more than 50 in at least one match
    SELECT DISTINCT player_id
    FROM player_match_runs
    WHERE match_runs > 50
),
player_total_runs AS (
    -- total career runs for each player
    SELECT
        player_id,
        SUM(runs_scored) AS total_runs
    FROM ball_runs
    GROUP BY player_id
)
-- average of total career runs for players who have at least one 50+ score
SELECT 
    ROUND(AVG(total_runs), 4) AS average_total_runs
FROM player_total_runs
WHERE player_id IN (SELECT player_id FROM qualified_players);