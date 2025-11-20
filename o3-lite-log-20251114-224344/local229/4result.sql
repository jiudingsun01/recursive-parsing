WITH ball_runs AS (
    /*  runs scored on every ball together with the two batsmen who were
        simultaneously at the crease (unordered pair : player_a – player_b)   */
    SELECT  b.match_id,
            b.innings_no,
            b.striker,
            b.non_striker,
            CASE WHEN b.striker < b.non_striker THEN b.striker ELSE b.non_striker END AS player_a,
            CASE WHEN b.striker < b.non_striker THEN b.non_striker ELSE b.striker END AS player_b,
            COALESCE(bs.runs_scored , 0)                                    AS runs_scored
    FROM    ball_by_ball      AS b
    LEFT JOIN batsman_scored  AS bs
           ON bs.match_id   = b.match_id
          AND bs.over_id    = b.over_id
          AND bs.ball_id    = b.ball_id
          AND bs.innings_no = b.innings_no
),
/*  aggregate to partnership level (for the complete innings);
    keep total partnership runs and individual contributions            */
partnerships AS (
    SELECT  match_id,
            player_a,
            player_b,
            SUM(runs_scored)                                                AS partnership_runs,
            SUM(CASE WHEN striker = player_a THEN runs_scored ELSE 0 END)   AS runs_player_a,
            SUM(CASE WHEN striker = player_b THEN runs_scored ELSE 0 END)   AS runs_player_b
    FROM    ball_runs
    GROUP BY match_id, player_a, player_b
),
/*  rank the partnerships inside every match by total runs                */
ranked AS (
    SELECT  p.*,
            RANK() OVER (PARTITION BY match_id ORDER BY partnership_runs DESC) AS rnk
    FROM    partnerships p
),
/*  keep only the highest–run partnership(s) per match                     */
top_partnerships AS (
    SELECT *
    FROM   ranked
    WHERE  rnk = 1
)
/*  arrange players according to the rules required in the output          */
SELECT  match_id,
        /*  decide which batsman is player-1                                */
        CASE
            WHEN runs_player_a > runs_player_b THEN player_a
            WHEN runs_player_a < runs_player_b THEN player_b
            /* equal individual runs – higher id becomes player-1          */
            ELSE CASE WHEN player_a > player_b THEN player_a ELSE player_b END
        END                                                                AS player1_id,

        CASE
            WHEN runs_player_a > runs_player_b THEN runs_player_a
            WHEN runs_player_a < runs_player_b THEN runs_player_b
            ELSE runs_player_a      /* equal for both players               */
        END                                                                AS player1_runs,

        /*  player-2 information                                            */
        CASE
            WHEN runs_player_a > runs_player_b THEN player_b
            WHEN runs_player_a < runs_player_b THEN player_a
            ELSE CASE WHEN player_a > player_b THEN player_b ELSE player_a END
        END                                                                AS player2_id,

        CASE
            WHEN runs_player_a > runs_player_b THEN runs_player_b
            WHEN runs_player_a < runs_player_b THEN runs_player_a
            ELSE runs_player_b      /* equal for both players               */
        END                                                                AS player2_runs,

        partnership_runs
FROM    top_partnerships
ORDER BY match_id, player1_id, player2_id;