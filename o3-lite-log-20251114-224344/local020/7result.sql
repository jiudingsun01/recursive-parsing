WITH runs AS (
    SELECT 
        b.bowler          AS bowler_id,
        SUM( COALESCE(bs.runs_scored,0) + COALESCE(er.extra_runs,0) ) AS runs_conceded
    FROM ball_by_ball b
    LEFT JOIN batsman_scored bs
           ON bs.match_id   = b.match_id
          AND bs.over_id    = b.over_id
          AND bs.ball_id    = b.ball_id
          AND bs.innings_no = b.innings_no
    LEFT JOIN extra_runs er
           ON er.match_id   = b.match_id
          AND er.over_id    = b.over_id
          AND er.ball_id    = b.ball_id
          AND er.innings_no = b.innings_no
    GROUP BY b.bowler
),
wickets AS (
    SELECT 
        b.bowler AS bowler_id,
        COUNT(*) AS wickets_taken
    FROM ball_by_ball b
    JOIN wicket_taken w
      ON w.match_id   = b.match_id
     AND w.over_id    = b.over_id
     AND w.ball_id    = b.ball_id
     AND w.innings_no = b.innings_no
    GROUP BY b.bowler
),
bowler_avgs AS (
    SELECT
        r.bowler_id,
        r.runs_conceded,
        w.wickets_taken,
        ROUND( CAST(r.runs_conceded AS FLOAT) / w.wickets_taken , 4 ) AS bowling_avg
    FROM runs r
    JOIN wickets w ON w.bowler_id = r.bowler_id
    WHERE w.wickets_taken > 0
)
SELECT p.player_name
FROM bowler_avgs ba
JOIN player p ON p.player_id = ba.bowler_id
ORDER BY ba.bowling_avg ASC
LIMIT 1;