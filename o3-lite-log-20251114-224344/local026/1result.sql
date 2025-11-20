WITH ball_runs AS (
    /* Runs (batsman + extras) conceded on every single delivery */
    SELECT  b.match_id,
            b.innings_no,
            b.over_id,
            b.ball_id,
            b.bowler,
            COALESCE(bs.runs_scored,0)              AS batsman_runs,
            COALESCE(er.extra_runs,0)               AS extra_runs
    FROM    ball_by_ball  AS b
    LEFT JOIN batsman_scored AS bs
           ON  bs.match_id  = b.match_id
           AND bs.over_id   = b.over_id
           AND bs.ball_id   = b.ball_id
           AND bs.innings_no= b.innings_no
    LEFT JOIN extra_runs AS er
           ON  er.match_id  = b.match_id
           AND er.over_id   = b.over_id
           AND er.ball_id   = b.ball_id
           AND er.innings_no= b.innings_no
), 

over_runs AS (
    /* Total runs in every over (an over is always bowled by one bowler) */
    SELECT  match_id,
            innings_no,
            over_id,
            bowler,
            SUM(batsman_runs + extra_runs) AS total_runs
    FROM    ball_runs
    GROUP BY match_id, innings_no, over_id
),

match_max AS (
    /* For every match find the biggest-conceded over(s) */
    SELECT  match_id,
            MAX(total_runs) AS max_over_runs
    FROM    over_runs
    GROUP BY match_id
),

match_max_over_details AS (
    /* Keep only those overs that were the worst in their own match */
    SELECT  o.match_id,
            o.innings_no,
            o.over_id,
            o.bowler,
            o.total_runs
    FROM    over_runs       AS o
    JOIN    match_max       AS m
           ON  m.match_id = o.match_id
          AND m.max_over_runs = o.total_runs
),

bowler_worst AS (
    /* For every bowler, what is the most runs he conceded in any such over? */
    SELECT  bowler,
            MAX(total_runs) AS runs_conceded
    FROM    match_max_over_details
    GROUP BY bowler
),

top_bowlers AS (
    /* Pick the three bowlers with the highest such value */
    SELECT  bowler,
            runs_conceded
    FROM    bowler_worst
    ORDER BY runs_conceded DESC
    LIMIT   3
),

top_bowlers_match AS (
    /* For each of those bowlers, fetch (one of) the match(es) where it happened */
    SELECT  tb.bowler,
            tb.runs_conceded,
            MIN(mmod.match_id) AS match_id          -- pick lowest id if happened more than once
    FROM    top_bowlers            AS tb
    JOIN    match_max_over_details AS mmod
           ON  mmod.bowler      = tb.bowler
          AND mmod.total_runs   = tb.runs_conceded
    GROUP BY tb.bowler, tb.runs_conceded
)

SELECT  p.player_name     AS bowler_name,
        tbm.match_id      AS match_with_max_over,
        tbm.runs_conceded AS runs_in_over
FROM    top_bowlers_match AS tbm
JOIN    player            AS p
       ON p.player_id = tbm.bowler
ORDER BY runs_in_over DESC, bowler_name;