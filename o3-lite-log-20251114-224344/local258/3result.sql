WITH deliveries AS (
    /*  Every ball with the information we need                */
    SELECT
        bb.match_id,
        bb.bowler              AS bowler_id,

        /* runs off the bat on this ball (ignore NULL -> 0)     */
        COALESCE(bs.runs_scored,0)                       AS bat_runs,

        /* legal-ball flag : wides / no-balls are NOT legal      */
        CASE 
            WHEN er.extra_type IN ('wides','noballs') 
                 THEN 0 
            ELSE 1 
        END                                              AS legal_ball,

        /* wicket credited to bowler (exclude run-outs etc.)    */
        CASE 
            WHEN wt.kind_out IS NOT NULL 
                 AND wt.kind_out NOT IN ('run out','retired hurt','obstructed the field') 
                 THEN 1 
            ELSE 0 
        END                                              AS is_wicket
    FROM ball_by_ball  AS bb
    LEFT JOIN batsman_scored AS bs
           ON bs.match_id = bb.match_id
          AND bs.over_id  = bb.over_id
          AND bs.ball_id  = bb.ball_id
          AND bs.innings_no = bb.innings_no
    LEFT JOIN extra_runs AS er
           ON er.match_id = bb.match_id
          AND er.over_id  = bb.over_id
          AND er.ball_id  = bb.ball_id
          AND er.innings_no = bb.innings_no
    LEFT JOIN wicket_taken AS wt
           ON wt.match_id = bb.match_id
          AND wt.over_id  = bb.over_id
          AND wt.ball_id  = bb.ball_id
          AND wt.innings_no = bb.innings_no
),
/*  Aggregate over complete career for every bowler            */
career AS (
    SELECT
        bowler_id,
        SUM(is_wicket)          AS total_wkts,
        SUM(bat_runs)           AS runs_conceded,
        SUM(legal_ball)         AS legal_balls
    FROM deliveries
    GROUP BY bowler_id
    HAVING SUM(legal_ball) > 0          -- keep only players who bowled at least one legal ball
),
/*  Aggregate per match to find best bowling figures            */
per_match AS (
    SELECT
        bowler_id,
        match_id,
        SUM(is_wicket)          AS wkts_in_match,
        SUM(bat_runs)           AS runs_in_match
    FROM deliveries
    GROUP BY bowler_id, match_id
),
/*  Pick the best match (most wickets, then least runs, then lowest match_id) */
best_match AS (
    SELECT
        bowler_id,
        wkts_in_match,
        runs_in_match,
        match_id,
        ROW_NUMBER() OVER (
            PARTITION BY bowler_id
            ORDER BY wkts_in_match DESC,
                     runs_in_match ASC,
                     match_id ASC
        ) AS rn
    FROM per_match
)
SELECT
    p.player_name                               AS bowler_name,
    c.total_wkts                                AS total_wickets,
    ROUND(1.0 * c.runs_conceded / (c.legal_balls / 6.0), 4)  AS economy_rate,
    ROUND(1.0 * c.legal_balls / NULLIF(c.total_wkts,0), 4)   AS strike_rate,
    CASE 
        WHEN bm.wkts_in_match IS NOT NULL 
        THEN (bm.wkts_in_match || '-' || bm.runs_in_match)
        ELSE NULL
    END                                         AS best_bowling
FROM career      AS c
JOIN player      AS p  ON p.player_id = c.bowler_id
LEFT JOIN best_match AS bm
       ON bm.bowler_id = c.bowler_id AND bm.rn = 1
ORDER BY total_wickets DESC, bowler_name;