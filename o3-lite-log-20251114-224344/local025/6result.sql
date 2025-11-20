WITH
/* 1. Put every individual run (batsman + extras) into one list            */
combined_runs AS (
    SELECT match_id,
           innings_no,
           over_id,
           runs_scored          AS runs
    FROM   batsman_scored

    UNION ALL

    SELECT match_id,
           innings_no,
           over_id,
           extra_runs           AS runs
    FROM   extra_runs
),

/* 2. Total runs in every over of every innings of every match            */
over_totals AS (
    SELECT match_id,
           innings_no,
           over_id,
           SUM(runs)            AS total_runs
    FROM   combined_runs
    GROUP  BY match_id, innings_no, over_id
),

/* 3. For each match keep the single highest-scoring over                 */
match_best_over AS (
    SELECT match_id,
           innings_no,
           over_id,
           total_runs
    FROM (
        SELECT o.*,
               ROW_NUMBER() OVER (PARTITION BY match_id
                                  ORDER BY total_runs DESC,
                                           innings_no,
                                           over_id) AS rn
        FROM   over_totals o
    )
    WHERE  rn = 1
),

/* 4. Pick the bowler who delivered that over (first ball in the over)    */
over_bowler AS (
    SELECT match_id,
           innings_no,
           over_id,
           bowler
    FROM (
        SELECT match_id,
               innings_no,
               over_id,
               bowler,
               ROW_NUMBER() OVER (PARTITION BY match_id, innings_no, over_id
                                  ORDER BY ball_id) AS rn
        FROM   ball_by_ball
    )
    WHERE  rn = 1
),

/* 5. Combine best-over information with its bowler                       */
match_detail AS (
    SELECT m.match_id,
           m.innings_no,
           m.over_id,
           m.total_runs          AS highest_over_runs,
           b.bowler
    FROM   match_best_over m
    JOIN   over_bowler     b
           ON  m.match_id   = b.match_id
           AND m.innings_no = b.innings_no
           AND m.over_id    = b.over_id
)

/* 6. Return the required per-match details plus the overall average      */
SELECT  match_id,
        innings_no,
        over_id,
        highest_over_runs,
        bowler,
        ROUND( (SELECT AVG(highest_over_runs) FROM match_detail), 4) 
            AS average_highest_over_runs
FROM    match_detail
ORDER BY match_id;