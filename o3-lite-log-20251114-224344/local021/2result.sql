WITH player_match_runs AS (
    SELECT 
        b.match_id,
        b.striker AS player_id,
        SUM(bs.runs_scored) AS total_runs
    FROM ball_by_ball b
    JOIN batsman_scored bs
      ON b.match_id = bs.match_id
     AND b.over_id  = bs.over_id
     AND b.ball_id  = bs.ball_id
     AND b.innings_no = bs.innings_no
    GROUP BY b.match_id, b.striker
)
SELECT 
    ROUND(AVG(total_runs), 4) AS average_runs
FROM player_match_runs
WHERE total_runs > 50;