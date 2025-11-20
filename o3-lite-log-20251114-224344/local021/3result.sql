WITH runs_per_match AS (
    /* total runs scored by every striker in every match */
    SELECT
        bb.striker        AS player_id,
        bb.match_id,
        SUM(bs.runs_scored) AS total_runs
    FROM ball_by_ball AS bb
    JOIN batsman_scored AS bs
      ON bb.match_id   = bs.match_id
     AND bb.over_id    = bs.over_id
     AND bb.ball_id    = bs.ball_id
     AND bb.innings_no = bs.innings_no
    GROUP BY
        bb.striker,
        bb.match_id
),
fifty_plus AS (
    /* keep only those innings where the striker scored more than 50 runs */
    SELECT total_runs
    FROM runs_per_match
    WHERE total_runs > 50
)
SELECT
    ROUND(AVG(total_runs), 4) AS average_total_runs
FROM fifty_plus;