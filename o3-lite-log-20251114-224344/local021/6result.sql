WITH player_match_runs AS (
    -- total runs scored by each striker in every match
    SELECT 
        bb.match_id,
        bb.striker   AS player_id,
        SUM(bs.runs_scored) AS total_runs
    FROM ball_by_ball AS bb
    JOIN batsman_scored AS bs
      ON bb.match_id = bs.match_id
     AND bb.over_id  = bs.over_id
     AND bb.ball_id  = bs.ball_id
     AND bb.innings_no = bs.innings_no
    GROUP BY bb.match_id, bb.striker
),
fifty_plus AS (
    -- keep only (match, striker) pairs where striker scored > 50 runs
    SELECT total_runs
    FROM player_match_runs
    WHERE total_runs > 50
)
-- average of those 50+ scores
SELECT ROUND(AVG(total_runs), 4) AS average_runs
FROM fifty_plus;