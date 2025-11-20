WITH delivery_runs AS (
    /* Runs conceded by each bowler for every delivery */
    SELECT
        b.bowler,
        COALESCE(bs.runs_scored, 0) +
        COALESCE(
            CASE 
                WHEN er.extra_type IN ('wides', 'noballs') 
                THEN er.extra_runs 
            END, 0
        ) AS runs_conceded_in_ball
    FROM ball_by_ball AS b
    LEFT JOIN batsman_scored AS bs
           ON  b.match_id  = bs.match_id
           AND b.over_id   = bs.over_id
           AND b.ball_id   = bs.ball_id
           AND b.innings_no= bs.innings_no
    LEFT JOIN extra_runs  AS er
           ON  b.match_id  = er.match_id
           AND b.over_id   = er.over_id
           AND b.ball_id   = er.ball_id
           AND b.innings_no= er.innings_no
),
bowler_total_runs AS (
    /* Total runs conceded by each bowler (charged to bowler) */
    SELECT
        bowler,
        SUM(runs_conceded_in_ball) AS total_runs_conceded
    FROM delivery_runs
    GROUP BY bowler
),
bowler_wickets AS (
    /* Wickets credited to each bowler (exclude run-outs) */
    SELECT
        b.bowler,
        COUNT(*) AS wickets
    FROM wicket_taken  AS w
    JOIN ball_by_ball AS b
         ON  w.match_id   = b.match_id
         AND w.over_id    = b.over_id
         AND w.ball_id    = b.ball_id
         AND w.innings_no = b.innings_no
    WHERE w.kind_out <> 'run out'
    GROUP BY b.bowler
),
bowler_stats AS (
    /* Bowling average for bowlers who have taken at least one wicket */
    SELECT
        r.bowler,
        r.total_runs_conceded * 1.0 / w.wickets AS bowling_average
    FROM bowler_total_runs AS r
    JOIN bowler_wickets   AS w
         ON r.bowler = w.bowler
)
SELECT
    p.player_name,
    bs.bowling_average
FROM bowler_stats AS bs
JOIN player AS p
     ON bs.bowler = p.player_id
ORDER BY bs.bowling_average ASC
LIMIT 1;