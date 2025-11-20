WITH runs_per_over AS (
    /* total runs conceded by every bowler in every over of every innings
       (normal + extra runs)                                               */
    SELECT 
        b.match_id,
        b.innings_no,
        b.over_id,
        b.bowler,
        COALESCE(SUM(bs.runs_scored),0)              + 
        COALESCE(SUM(er.extra_runs   ),0) AS runs_conceded
    FROM ball_by_ball AS b
    LEFT JOIN batsman_scored AS bs
           ON bs.match_id  = b.match_id
          AND bs.over_id   = b.over_id
          AND bs.ball_id   = b.ball_id
          AND bs.innings_no= b.innings_no
    LEFT JOIN extra_runs  AS er
           ON er.match_id  = b.match_id
          AND er.over_id   = b.over_id
          AND er.ball_id   = b.ball_id
          AND er.innings_no= b.innings_no
    GROUP BY 
        b.match_id, b.innings_no, b.over_id, b.bowler
),
/* for every match find the maximum runs conceded in any single over       */
match_max_over AS (
    SELECT 
        match_id,
        MAX(runs_conceded) AS max_runs_in_match
    FROM runs_per_over
    GROUP BY match_id
),
/* keep only those overs that are the most expensive within their match    */
candidate_overs AS (
    SELECT 
        r.match_id,
        r.bowler,
        r.runs_conceded
    FROM runs_per_over AS r
    JOIN match_max_over AS m
      ON  r.match_id = m.match_id
      AND r.runs_conceded = m.max_runs_in_match
),
/* for every bowler, keep his single most expensive over (pick earliest
   match_id if there are ties)                                             */
bowler_best_over AS (
    SELECT 
        co.bowler,
        MIN(co.match_id) AS match_id,     -- earliest match for the peak
        MAX(co.runs_conceded) AS best_runs
    FROM candidate_overs AS co
    GROUP BY co.bowler
),
/* top 3 bowlers by the runs conceded in that single over                  */
top3 AS (
    SELECT *
    FROM bowler_best_over
    ORDER BY best_runs DESC
    LIMIT 3
)
SELECT 
    p.player_name       AS bowler_name,
    t.match_id,
    t.best_runs         AS runs_conceded
FROM top3 AS t
JOIN player AS p
  ON p.player_id = t.bowler
ORDER BY t.best_runs DESC;