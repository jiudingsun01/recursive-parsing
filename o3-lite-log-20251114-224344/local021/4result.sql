WITH player_match_runs AS (
    SELECT
        bb.striker          AS player_id,
        bb.match_id,
        SUM(bs.runs_scored) AS total_runs
    FROM batsman_scored AS bs
    JOIN ball_by_ball  AS bb
      ON  bs.match_id   = bb.match_id
      AND bs.over_id    = bb.over_id
      AND bs.ball_id    = bb.ball_id
      AND bs.innings_no = bb.innings_no
    GROUP BY bb.match_id, bb.striker
    HAVING total_runs > 50
)
SELECT ROUND(AVG(total_runs), 4) AS average_runs
FROM player_match_runs;