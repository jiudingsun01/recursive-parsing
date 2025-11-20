WITH delivery_info AS (
    /* 1.  Bring together every delivery with the two men at the crease      */
    /*     – striker & non-striker – together with                           */
    /*     a) runs credited to the striker (batsman_scored)                  */
    /*     b) any extra runs (extra_runs, 0 when none).                      */
    SELECT  bb.match_id,
            /* normalise the pair so one row represents the partnership      */
            CASE WHEN bb.striker < bb.non_striker THEN bb.striker 
                 ELSE bb.non_striker END            AS partner_low_id,
            CASE WHEN bb.striker < bb.non_striker THEN bb.non_striker 
                 ELSE bb.striker END                AS partner_high_id,
            bs.runs_scored                          AS striker_runs,
            COALESCE(er.extra_runs,0)               AS extra_runs,
            bb.striker                              AS striker_id
    FROM            ball_by_ball   AS bb
    JOIN            batsman_scored AS bs
           ON  bs.match_id  = bb.match_id
           AND bs.over_id   = bb.over_id
           AND bs.ball_id   = bb.ball_id
           AND bs.innings_no= bb.innings_no
    LEFT JOIN       extra_runs     AS er
           ON  er.match_id  = bb.match_id
           AND er.over_id   = bb.over_id
           AND er.ball_id   = bb.ball_id
           AND er.innings_no= bb.innings_no
),
partnerships AS (
    /* 2.  Aggregate to partnership level                                    */
    SELECT  match_id,
            partner_low_id  AS player_a,      -- provisional player A
            partner_high_id AS player_b,      -- provisional player B
            SUM(striker_runs + extra_runs)                    AS partnership_runs,
            SUM(CASE WHEN striker_id = partner_low_id  THEN striker_runs ELSE 0 END) AS runs_a,
            SUM(CASE WHEN striker_id = partner_high_id THEN striker_runs ELSE 0 END) AS runs_b
    FROM    delivery_info
    GROUP BY match_id, partner_low_id, partner_high_id
),
max_partnerships AS (
    /* 3.  Keep only the highest-scoring partnership(s) in every match       */
    SELECT  p.*,
            MAX(partnership_runs) OVER (PARTITION BY match_id) AS max_run_in_match
    FROM    partnerships p
)
SELECT  match_id,

        /* ---- decide who is player-1 & player-2 per the required rules ----*/
        CASE
            WHEN runs_a > runs_b THEN player_a
            WHEN runs_b > runs_a THEN player_b
            /* equal individual scores – higher id becomes player-1 */
            ELSE CASE WHEN player_a > player_b THEN player_a ELSE player_b END
        END                                             AS player1_id,

        CASE
            WHEN runs_a > runs_b THEN runs_a
            WHEN runs_b > runs_a THEN runs_b
            ELSE runs_a            -- same as runs_b when equal
        END                                             AS player1_score,

        CASE
            WHEN runs_a > runs_b THEN player_b
            WHEN runs_b > runs_a THEN player_a
            /* equal individual scores – lower id becomes player-2 */
            ELSE CASE WHEN player_a > player_b THEN player_b ELSE player_a END
        END                                             AS player2_id,

        CASE
            WHEN runs_a > runs_b THEN runs_b
            WHEN runs_b > runs_a THEN runs_a
            ELSE runs_b            -- same as runs_a when equal
        END                                             AS player2_score,

        partnership_runs                               AS total_partnership_runs
FROM    max_partnerships
WHERE   partnership_runs = max_run_in_match
ORDER BY match_id, total_partnership_runs DESC, player1_id DESC, player2_id DESC;