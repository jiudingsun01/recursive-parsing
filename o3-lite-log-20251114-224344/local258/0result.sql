WITH
-- 1.  Balls and runs (only off the bat) bowled by each bowler in every match
runs_balls AS (
    SELECT  b."bowler"            AS bowler_id,
            b."match_id"          AS match_id,
            COUNT(*)              AS balls_bowled,
            COALESCE( SUM( COALESCE(s."runs_scored",0) ), 0 )  AS runs_conceded
    FROM    ball_by_ball  b
    LEFT JOIN batsman_scored s
           ON s."match_id"  = b."match_id"
          AND s."over_id"   = b."over_id"
          AND s."ball_id"   = b."ball_id"
          AND s."innings_no"= b."innings_no"
    GROUP BY b."bowler", b."match_id"
),

-- 2.  Wickets credited to the bowler in every match
wickets AS (
    SELECT  b."bowler"   AS bowler_id,
            b."match_id" AS match_id,
            COUNT(*)     AS wickets
    FROM    wicket_taken w
    JOIN    ball_by_ball b
           ON b."match_id"  = w."match_id"
          AND b."over_id"   = w."over_id"
          AND b."ball_id"   = w."ball_id"
          AND b."innings_no"= w."innings_no"
    --  Exclude dismissals not attributed to the bowler
    WHERE   LOWER(w."kind_out") NOT LIKE '%run out%'
    GROUP BY b."bowler", b."match_id"
),

-- 3.  Combine per-match numbers
per_match AS (
    SELECT  rb.bowler_id,
            rb.match_id,
            rb.balls_bowled,
            rb.runs_conceded,
            COALESCE(w.wickets,0) AS wickets
    FROM    runs_balls rb
    LEFT JOIN wickets w
           ON w.bowler_id = rb.bowler_id
          AND w.match_id  = rb.match_id
),

-- 4.  Aggregate career figures for each bowler
career AS (
    SELECT  bowler_id,
            SUM(wickets)        AS total_wickets,
            SUM(runs_conceded)  AS total_runs,
            SUM(balls_bowled)   AS total_balls
    FROM    per_match
    GROUP BY bowler_id
),

-- 5.  Best bowling performance (most wickets, then fewest runs) for each bowler
best AS (
    SELECT  pm.bowler_id,
            pm.wickets,
            pm.runs_conceded
    FROM    per_match pm
    WHERE   pm.wickets = (
                SELECT MAX(p2.wickets)
                FROM   per_match p2
                WHERE  p2.bowler_id = pm.bowler_id
            )
      AND   pm.runs_conceded = (
                SELECT MIN(p3.runs_conceded)
                FROM   per_match p3
                WHERE  p3.bowler_id = pm.bowler_id
                  AND  p3.wickets   = pm.wickets
            )
    GROUP BY pm.bowler_id   -- removes possible duplicates
)

-- 6.  Final output
SELECT  pl."player_name",
        c.total_wickets                                           AS total_wickets,
        ROUND( (c.total_runs * 6.0) / c.total_balls , 4)          AS economy_rate,
        ROUND( CASE WHEN c.total_wickets > 0 
                    THEN (c.total_balls * 1.0) / c.total_wickets 
               END , 4)                                           AS strike_rate,
        best.wickets || '-' || best.runs_conceded                 AS best_bowling
FROM    career c
JOIN    player pl ON pl."player_id" = c.bowler_id
LEFT JOIN best ON best.bowler_id = c.bowler_id
ORDER BY c.total_wickets DESC, pl."player_name";