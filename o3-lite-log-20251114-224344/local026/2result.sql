WITH over_runs AS (
    /*Runs conceded by a bowler in every over of every match*/
    SELECT 
        b.match_id,
        b.over_id,
        b.bowler,                      -- bowler’s player_id
        SUM( COALESCE(bs.runs_scored,0)
           + COALESCE(er.extra_runs ,0) ) AS runs_conceded
    FROM ball_by_ball AS b
    LEFT JOIN batsman_scored AS bs
           ON b.match_id   = bs.match_id
          AND b.over_id    = bs.over_id
          AND b.ball_id    = bs.ball_id
          AND b.innings_no = bs.innings_no
    LEFT JOIN extra_runs  AS er
           ON b.match_id   = er.match_id
          AND b.over_id    = er.over_id
          AND b.ball_id    = er.ball_id
          AND b.innings_no = er.innings_no
    GROUP BY b.match_id , b.over_id , b.bowler
),
match_max AS (
    /*Maximum runs conceded in a single over for each match*/
    SELECT match_id,
           MAX(runs_conceded) AS max_runs
    FROM over_runs
    GROUP BY match_id
),
max_overs AS (
    /*Only those overs which are the costliest (max) in their match*/
    SELECT o.match_id,
           o.over_id,
           o.bowler,
           o.runs_conceded
    FROM over_runs AS o
    JOIN match_max AS m
      ON o.match_id     = m.match_id
     AND o.runs_conceded = m.max_runs
),
bowler_best AS (
    /*For every bowler, find the highest runs they conceded  
      in any of those ‘max-overs’ across all matches*/
    SELECT bowler,
           MAX(runs_conceded) AS best_runs
    FROM max_overs
    GROUP BY bowler
),
bowler_best_match AS (
    /*Pick the match (smallest match_id in case of ties) where that
      bowler conceded those best_runs*/
    SELECT 
        bb.bowler,
        ( SELECT MIN(match_id)
          FROM max_overs mo
          WHERE mo.bowler        = bb.bowler
            AND mo.runs_conceded = bb.best_runs
        ) AS match_id,
        bb.best_runs
    FROM bowler_best AS bb
)
SELECT 
    p.player_name        AS bowler_name,
    bm.match_id,
    bm.best_runs         AS runs_conceded_in_over
FROM bowler_best_match AS bm
JOIN player AS p
  ON p.player_id = bm.bowler
ORDER BY bm.best_runs DESC, bm.match_id
LIMIT 3;