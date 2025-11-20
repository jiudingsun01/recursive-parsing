WITH per_player_match AS (
    SELECT
        b.match_id,
        bb.striker AS player_id,
        SUM(b.runs_scored) AS total_runs
    FROM batsman_scored AS b
    JOIN ball_by_ball AS bb
      ON bb.match_id   = b.match_id
     AND bb.over_id    = b.over_id
     AND bb.ball_id    = b.ball_id
     AND bb.innings_no = b.innings_no
    GROUP BY b.match_id, bb.striker
    HAVING total_runs > 50
)
SELECT ROUND(AVG(total_runs), 4) AS average_runs_over_50
FROM per_player_match;