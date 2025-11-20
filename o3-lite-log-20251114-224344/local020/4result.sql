WITH delivery_runs AS (
    SELECT 
        b."bowler" AS player_id,
        COALESCE(bs."runs_scored",0) +
        COALESCE(
            CASE 
                WHEN er."extra_type" IN ('legbyes','byes') THEN 0 
                ELSE er."extra_runs" 
            END,0) AS runs_conceded
    FROM ball_by_ball b
    LEFT JOIN batsman_scored bs
        ON bs.match_id = b.match_id 
       AND bs.over_id  = b.over_id  
       AND bs.ball_id  = b.ball_id  
       AND bs.innings_no = b.innings_no
    LEFT JOIN extra_runs er
        ON er.match_id = b.match_id 
       AND er.over_id  = b.over_id  
       AND er.ball_id  = b.ball_id  
       AND er.innings_no = b.innings_no
),
bowler_runs AS (
    SELECT player_id,
           SUM(runs_conceded) AS runs_conceded
    FROM delivery_runs
    GROUP BY player_id
),
bowler_wkts AS (
    SELECT b."bowler" AS player_id,
           COUNT(*)    AS wickets
    FROM wicket_taken w
    JOIN ball_by_ball b
         ON b.match_id = w.match_id 
        AND b.over_id  = w.over_id  
        AND b.ball_id  = w.ball_id  
        AND b.innings_no = w.innings_no
    GROUP BY b."bowler"
),
bowling_avg AS (
    SELECT r.player_id,
           r.runs_conceded * 1.0 / w.wickets AS bowling_avg
    FROM bowler_runs  r
    JOIN bowler_wkts w
      ON r.player_id = w.player_id
    WHERE w.wickets > 0
)
SELECT p.player_name,
       ROUND(b.bowling_avg,4) AS bowling_average
FROM bowling_avg b
JOIN player p ON p.player_id = b.player_id
ORDER BY b.bowling_avg
LIMIT 1;