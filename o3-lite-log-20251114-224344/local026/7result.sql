WITH ball_runs AS (
    /* 1.  Runs conceded on every ball  */
    SELECT 
        b.match_id,
        b.innings_no,
        b.over_id,
        b.ball_id,
        b.bowler,
        COALESCE(bs.runs_scored,0)        AS batsman_runs,
        COALESCE(er.extra_runs,0)         AS extra_runs
    FROM ball_by_ball AS b
    LEFT JOIN batsman_scored AS bs
           ON bs.match_id  = b.match_id
          AND bs.innings_no= b.innings_no
          AND bs.over_id   = b.over_id
          AND bs.ball_id   = b.ball_id
    LEFT JOIN extra_runs   AS er
           ON er.match_id  = b.match_id
          AND er.innings_no= b.innings_no
          AND er.over_id   = b.over_id
          AND er.ball_id   = b.ball_id
),
over_runs AS (
    /* 2.  Total runs conceded in each over by the bowler */
    SELECT
        match_id,
        innings_no,
        over_id,
        bowler,
        SUM(batsman_runs + extra_runs) AS total_runs
    FROM ball_runs
    GROUP BY match_id, innings_no, over_id, bowler
),
match_max_over AS (
    /* 3.  Maximum runs conceded in a single over within every match */
    SELECT
        match_id,
        MAX(total_runs) AS max_runs
    FROM over_runs
    GROUP BY match_id
),
candidate_overs AS (
    /* 4.  Overs that were the most expensive in their respective matches */
    SELECT o.*
    FROM   over_runs      AS o
    JOIN   match_max_over AS m
           ON m.match_id = o.match_id
          AND m.max_runs = o.total_runs
)
-- 5.  Top-3 bowlers (and the match) who conceded the highest runs
SELECT 
    p.player_name                       AS bowler_name,
    c.match_id,
    c.total_runs                        AS runs_conceded_in_over
FROM   candidate_overs AS c
JOIN   player          AS p
       ON p.player_id = c.bowler
ORDER BY c.total_runs DESC, p.player_name
LIMIT 3;