WITH player_runs AS (
    /* runs scored by every player in every match                          */
    SELECT  bb.match_id,
            bb.striker                              AS player_id,
            SUM(bs.runs_scored)                     AS runs
    FROM    ball_by_ball   bb
    JOIN    batsman_scored bs
           ON  bb.match_id   = bs.match_id
           AND bb.over_id    = bs.over_id
           AND bb.ball_id    = bs.ball_id
           AND bb.innings_no = bs.innings_no
    GROUP BY bb.match_id,
             bb.striker
),
partnership_ball AS (
    /* runs (batsman + extras) attributed to the two players who were
       together at the crease on a particular ball                          */
    SELECT  bb.match_id,
            CASE WHEN bb.striker <  bb.non_striker THEN bb.striker
                                                     ELSE bb.non_striker END AS p_low,
            CASE WHEN bb.striker <  bb.non_striker THEN bb.non_striker
                                                     ELSE bb.striker     END AS p_high,
            COALESCE(bs.runs_scored,0) + COALESCE(er.extra_runs,0)        AS runs_in_ball
    FROM    ball_by_ball bb
    LEFT JOIN batsman_scored bs
           ON  bb.match_id   = bs.match_id
           AND bb.over_id    = bs.over_id
           AND bb.ball_id    = bs.ball_id
           AND bb.innings_no = bs.innings_no
    LEFT JOIN extra_runs    er
           ON  bb.match_id   = er.match_id
           AND bb.over_id    = er.over_id
           AND bb.ball_id    = er.ball_id
           AND bb.innings_no = er.innings_no
),
partnership_runs AS (
    /* total partnership runs for every distinct pair in every match        */
    SELECT  match_id,
            p_low,
            p_high,
            SUM(runs_in_ball)                    AS partnership_total
    FROM    partnership_ball
    GROUP BY match_id,
             p_low,
             p_high
),
max_partnership AS (
    /* identify the highest-scoring partnership(s) for every match          */
    SELECT  pr.*,
            MAX(pr.partnership_total) OVER (PARTITION BY pr.match_id) AS max_total
    FROM    partnership_runs pr
),
best_partnership AS (
    SELECT  *
    FROM    max_partnership
    WHERE   partnership_total = max_total
),
add_scores AS (
    /* attach individual match-runs of each member of the partnership       */
    SELECT  bp.match_id,
            bp.p_low                         AS p_low_id,
            COALESCE(pl1.runs,0)             AS p_low_runs,
            bp.p_high                        AS p_high_id,
            COALESCE(pl2.runs,0)             AS p_high_runs,
            bp.partnership_total
    FROM    best_partnership bp
    LEFT JOIN player_runs pl1
           ON  bp.match_id = pl1.match_id
           AND bp.p_low    = pl1.player_id
    LEFT JOIN player_runs pl2
           ON  bp.match_id = pl2.match_id
           AND bp.p_high   = pl2.player_id
),
ordered AS (
    /* ensure the player with the higher individual score (or higher id
       when equal) is shown first                                           */
    SELECT  match_id,
            CASE WHEN p_low_runs > p_high_runs
                      OR (p_low_runs = p_high_runs AND p_low_id > p_high_id)
                 THEN p_low_id  ELSE p_high_id  END           AS player1_id,
            CASE WHEN p_low_runs > p_high_runs
                      OR (p_low_runs = p_high_runs AND p_low_id > p_high_id)
                 THEN p_low_runs ELSE p_high_runs END         AS player1_score,
            CASE WHEN p_low_runs > p_high_runs
                      OR (p_low_runs = p_high_runs AND p_low_id > p_high_id)
                 THEN p_high_id ELSE p_low_id END             AS player2_id,
            CASE WHEN p_low_runs > p_high_runs
                      OR (p_low_runs = p_high_runs AND p_low_id > p_high_id)
                 THEN p_high_runs ELSE p_low_runs END         AS player2_score,
            partnership_total                                 AS partnership_score
    FROM    add_scores
)
SELECT  match_id,
        player1_id,
        player1_score,
        player2_id,
        player2_score,
        partnership_score
FROM    ordered
ORDER BY match_id,
         player1_id DESC,
         player2_id DESC;