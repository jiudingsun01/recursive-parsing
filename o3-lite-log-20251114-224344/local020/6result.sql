WITH ball_runs AS (
    SELECT 
        b."bowler",
        COALESCE(bs."runs_scored",0) + COALESCE(er."extra_runs",0) AS runs_conceded
    FROM "ball_by_ball" b
    LEFT JOIN "batsman_scored" bs
           ON bs."match_id"  = b."match_id"
          AND bs."over_id"   = b."over_id"
          AND bs."ball_id"   = b."ball_id"
          AND bs."innings_no"= b."innings_no"
    LEFT JOIN "extra_runs" er
           ON er."match_id"  = b."match_id"
          AND er."over_id"   = b."over_id"
          AND er."ball_id"   = b."ball_id"
          AND er."innings_no"= b."innings_no"
),
runs_stats AS (
    SELECT 
        bowler,
        SUM(runs_conceded) AS runs_conceded
    FROM ball_runs
    GROUP BY bowler
),
wicket_stats AS (
    SELECT 
        b."bowler",
        COUNT(*) AS wickets
    FROM "wicket_taken" w
    JOIN "ball_by_ball" b
         ON b."match_id"  = w."match_id"
        AND b."over_id"   = w."over_id"
        AND b."ball_id"   = w."ball_id"
        AND b."innings_no"= w."innings_no"
    WHERE LOWER(w."kind_out") <> 'run out'   -- exclude run-outs (not credited to the bowler)
    GROUP BY b."bowler"
),
bowling_avg AS (
    SELECT 
        r.bowler,
        CAST(r.runs_conceded AS REAL) / w.wickets AS avg_per_wicket
    FROM runs_stats  r
    JOIN wicket_stats w ON r.bowler = w.bowler
    WHERE w.wickets > 0
)
SELECT 
    p."player_name"
FROM bowling_avg ba
JOIN "player" p ON p."player_id" = ba.bowler
ORDER BY ba.avg_per_wicket ASC
LIMIT 1;