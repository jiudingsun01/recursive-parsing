WITH delivery_runs AS (
    SELECT  bb.match_id,
            bb.over_id,
            bb.ball_id,
            bb.bowler AS player_id,
            COALESCE(bs.runs_scored, 0) +
            COALESCE(
                CASE 
                    WHEN er.extra_type IS NOT NULL 
                         AND er.extra_type NOT IN ('byes', 'legbyes')
                    THEN er.extra_runs 
                    ELSE 0 
                END, 0
            ) AS runs_conceded
    FROM ball_by_ball bb
    LEFT JOIN batsman_scored bs USING(match_id, over_id, ball_id)
    LEFT JOIN extra_runs  er USING(match_id, over_id, ball_id)
),
bowler_runs AS (
    SELECT player_id,
           SUM(runs_conceded) AS runs_conceded
    FROM delivery_runs
    GROUP BY player_id
),
bowler_wickets AS (
    SELECT bb.bowler AS player_id,
           COUNT(*)   AS wickets
    FROM wicket_taken wt
    JOIN ball_by_ball bb USING(match_id, over_id, ball_id)
    WHERE wt.kind_out <> 'run out'      -- run-outs aren’t credited to the bowler
    GROUP BY bb.bowler
),
bowler_stats AS (
    SELECT br.player_id,
           br.runs_conceded,
           bw.wickets,
           CAST(br.runs_conceded AS REAL) / bw.wickets AS bowling_average
    FROM bowler_runs    br
    JOIN bowler_wickets bw ON br.player_id = bw.player_id
    WHERE bw.wickets > 0                      -- ensure division is valid
)
SELECT p.player_name,
       bs.bowling_average
FROM bowler_stats bs
JOIN player p ON p.player_id = bs.player_id
ORDER BY bs.bowling_average ASC
LIMIT 1;