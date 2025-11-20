WITH ball_runs AS (            -- runs given away on every individual ball
    SELECT  b.match_id ,
            b.over_id ,
            b.bowler ,
            COALESCE(s.runs_scored ,0) +          -- runs off the bat
            COALESCE(e.extra_runs ,0)  AS runs    -- all kinds of extras
    FROM    ball_by_ball  AS b
    LEFT JOIN batsman_scored AS s
           ON  s.match_id = b.match_id
           AND s.over_id  = b.over_id
           AND s.ball_id  = b.ball_id
           AND s.innings_no = b.innings_no
    LEFT JOIN extra_runs    AS e
           ON  e.match_id = b.match_id
           AND e.over_id  = b.over_id
           AND e.ball_id  = b.ball_id
           AND e.innings_no = b.innings_no
),

over_runs AS (                 -- total runs conceded in every over by its bowler
    SELECT  match_id ,
            over_id ,
            bowler ,
            SUM(runs) AS total_runs
    FROM    ball_runs
    GROUP BY match_id , over_id , bowler
),

max_over_in_match AS (         -- the biggest-scoring over of every match
    SELECT  match_id ,
            MAX(total_runs) AS max_runs
    FROM    over_runs
    GROUP BY match_id
),

qualified_overs AS (           -- keep only those overs that were the biggest in their match
    SELECT  o.*
    FROM    over_runs o
    JOIN    max_over_in_match m
           ON m.match_id = o.match_id
          AND m.max_runs = o.total_runs
),

bowler_best AS (               -- for each bowler grab the over where he gave away the most
    SELECT  bowler ,
            match_id ,
            total_runs ,
            ROW_NUMBER() OVER (PARTITION BY bowler
                               ORDER BY total_runs DESC , match_id) AS rn
    FROM    qualified_overs
),

best_per_bowler AS (
    SELECT  bowler , match_id , total_runs
    FROM    bowler_best
    WHERE   rn = 1                       -- one worst over per bowler
),

top3 AS (                       -- 3 worst such overs among all bowlers
    SELECT  *
    FROM    best_per_bowler
    ORDER BY total_runs DESC
    LIMIT 3
)

SELECT  p.player_name  AS bowler_name ,
        t.total_runs   AS runs_conceded ,
        t.match_id
FROM    top3 t
JOIN    player p
       ON p.player_id = t.bowler
ORDER BY runs_conceded DESC;