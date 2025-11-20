WITH runs_per_over AS (
    /* 1.  Runs conceded by each bowler in every over                  */
    SELECT  b.match_id,
            b.innings_no,
            b.over_id,
            b.bowler,                         -- bowler-id
            SUM( COALESCE(bs.runs_scored,0)        /* batsman runs   */
               + COALESCE(er.extra_runs ,0) )      /* + all extras   */
            AS runs_conceded
    FROM          ball_by_ball     AS b
    LEFT JOIN     batsman_scored   AS bs
           ON  b.match_id = bs.match_id
           AND b.innings_no = bs.innings_no
           AND b.over_id  = bs.over_id
           AND b.ball_id  = bs.ball_id
    LEFT JOIN     extra_runs       AS er
           ON  b.match_id = er.match_id
           AND b.innings_no = er.innings_no
           AND b.over_id  = er.over_id
           AND b.ball_id  = er.ball_id
    GROUP BY b.match_id, b.innings_no, b.over_id, b.bowler
),

max_runs_match AS (
    /* 2.  Maximum runs conceded in any over of every match            */
    SELECT match_id,
           MAX(runs_conceded) AS max_runs_in_match
    FROM   runs_per_over
    GROUP BY match_id
),

max_overs AS (
    /* 3.  Keep only those overs that were the most expensive
            one(s) in their respective match                           */
    SELECT rpo.*
    FROM   runs_per_over rpo
    JOIN   max_runs_match mrm
           ON  rpo.match_id = mrm.match_id
           AND rpo.runs_conceded = mrm.max_runs_in_match
),

best_over_per_bowler AS (
    /* 4.  For every bowler, keep his single worst (highest-runs)
            over among the “most-expensive” overs of each match        */
    SELECT mo.bowler,
           p.player_name,
           mo.match_id,
           mo.runs_conceded
    FROM   (
              SELECT mo.*,
                     ROW_NUMBER() OVER (PARTITION BY mo.bowler
                                        ORDER BY mo.runs_conceded DESC, mo.match_id) AS rn
              FROM   max_overs mo
           ) mo
    JOIN   player p
           ON  mo.bowler = p.player_id
    WHERE  rn = 1                      /* one worst over for each bowler */
),

top3 AS (
    /* 5.  Pick the three bowlers who conceded the most runs
            in a single over (ties resolved by natural ordering)       */
    SELECT *
    FROM   best_over_per_bowler
    ORDER BY runs_conceded DESC
    LIMIT 3
)

/* 6.  Final result                                                    */
SELECT player_name  AS bowler_name,
       match_id,
       runs_conceded
FROM   top3;