WITH
/* 1.  Runs in every (match , innings , over) coming from batsmen                                */
batsman_runs AS (
    SELECT 
        match_id ,
        innings_no ,
        over_id ,
        SUM(runs_scored) AS runs
    FROM batsman_scored
    GROUP BY match_id , innings_no , over_id
),

/* 2.  Runs in every (match , innings , over) coming from extras                                 */
extra_runs_sum AS (
    SELECT
        match_id ,
        innings_no ,
        over_id ,
        SUM(extra_runs) AS runs
    FROM extra_runs
    GROUP BY match_id , innings_no , over_id
),

/* 3.  Total runs in every over (add batsman + extras)                                           */
over_totals AS (
    SELECT
        match_id ,
        innings_no ,
        over_id ,
        SUM(runs) AS total_runs
    FROM (
        SELECT * FROM batsman_runs
        UNION ALL
        SELECT * FROM extra_runs_sum
    )
    GROUP BY match_id , innings_no , over_id
),

/* 4.  For every match keep only those overs that share the maximum total runs                   */
max_over_raw AS (
    SELECT
        o.*
    FROM over_totals  AS o
    JOIN (
        SELECT 
            match_id ,
            MAX(total_runs) AS max_runs
        FROM over_totals
        GROUP BY match_id
    ) m
    ON  o.match_id = m.match_id
    AND o.total_runs = m.max_runs
),

/* 5.  Attach the bowler who started that over (first ball of that over)                         */
max_over_bowler AS (
    SELECT
        r.match_id ,
        r.innings_no ,
        r.over_id ,
        r.total_runs ,
        (
            SELECT bb.bowler
            FROM ball_by_ball AS bb
            WHERE bb.match_id  = r.match_id
              AND bb.innings_no = r.innings_no
              AND bb.over_id    = r.over_id
            ORDER BY bb.ball_id                       -- first delivery of the over
            LIMIT 1
        ) AS bowler_id
    FROM max_over_raw AS r
),

/* 6.  If a match has more than one over tied at the maximum runs, keep the earliest one         */
highest_over_each_match AS (
    SELECT
        match_id ,
        innings_no ,
        over_id ,
        bowler_id ,
        total_runs
    FROM (
        SELECT 
            mob.* ,
            ROW_NUMBER() OVER (
                PARTITION BY match_id 
                ORDER BY total_runs DESC , innings_no , over_id
            ) AS rn
        FROM max_over_bowler AS mob
    )
    WHERE rn = 1
)

/* 7.  Final answer: average of the highest-scoring overs across all matches                     */
SELECT 
    ROUND(AVG(total_runs),4) AS avg_highest_over_runs
FROM   highest_over_each_match;