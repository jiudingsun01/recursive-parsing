WITH over_runs AS (
    /* Runs conceded by every bowler in every over of every match          */
    SELECT  b.match_id,
            b.innings_no,
            b.over_id,
            b.bowler,
            SUM( COALESCE(bs.runs_scored,0) + COALESCE(er.extra_runs,0) ) AS runs_conceded
    FROM            ball_by_ball   AS b
    LEFT JOIN       batsman_scored AS bs
           ON  bs.match_id   = b.match_id
           AND bs.over_id    = b.over_id
           AND bs.ball_id    = b.ball_id
           AND bs.innings_no = b.innings_no
    LEFT JOIN       extra_runs     AS er
           ON  er.match_id   = b.match_id
           AND er.over_id    = b.over_id
           AND er.ball_id    = b.ball_id
           AND er.innings_no = b.innings_no
    GROUP BY b.match_id, b.innings_no, b.over_id, b.bowler
),
max_over_per_match AS (
    /* For every match, find how many runs were conceded in its costliest over */
    SELECT  match_id,
            MAX(runs_conceded)                  AS max_runs_in_match
    FROM    over_runs
    GROUP BY match_id
),
match_max_overs AS (
    /* Keep only those overs which are the most expensive ones of their match */
    SELECT  o.*
    FROM    over_runs o
    JOIN    max_over_per_match m
           ON  m.match_id           = o.match_id
          AND m.max_runs_in_match   = o.runs_conceded
),
bowler_max_over AS (
    /* For each bowler, what is the highest runs he conceded in such overs? */
    SELECT  bowler,
            MAX(runs_conceded)      AS max_runs_conceded
    FROM    match_max_overs
    GROUP BY bowler
),
bowler_best_match AS (
    /* Tie-break: if a bowler has more than one over with the same maximum,
       keep the one from the smallest match_id (arbitrary but deterministic) */
    SELECT  bmo.bowler,
            MIN(mmo.match_id)       AS match_id,
            bmo.max_runs_conceded
    FROM    bowler_max_over bmo
    JOIN    match_max_overs mmo
          ON  mmo.bowler        = bmo.bowler
         AND mmo.runs_conceded  = bmo.max_runs_conceded
    GROUP BY bmo.bowler, bmo.max_runs_conceded
),
ranked_bowlers AS (
    /* Rank bowlers by how many runs they conceded in that single over      */
    SELECT  p.player_name,
            bbm.match_id,
            bbm.max_runs_conceded   AS runs_in_over,
            ROW_NUMBER() OVER (ORDER BY bbm.max_runs_conceded DESC, bbm.bowler) AS rn
    FROM    bowler_best_match bbm
    JOIN    player p
          ON p.player_id = bbm.bowler
)
SELECT  player_name,
        match_id,
        runs_in_over
FROM    ranked_bowlers
WHERE   rn <= 3
ORDER BY runs_in_over DESC, player_name;