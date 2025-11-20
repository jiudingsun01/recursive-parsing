WITH ball_data AS (
    /* 1.  Bring every ball together with runs for the striker and the extras */
    SELECT  bb.match_id,
            bb.innings_no,
            /* keep the two batsmen on strike – we will treat the pair as unordered               */
            CASE WHEN bb.striker < bb.non_striker THEN bb.striker      ELSE bb.non_striker END AS player_low,
            CASE WHEN bb.striker < bb.non_striker THEN bb.non_striker ELSE bb.striker      END AS player_high,
            bb.striker,
            bb.non_striker,
            COALESCE(bs.runs_scored,0)                      AS batsman_runs,          -- runs credited to striker
            COALESCE(er.extra_runs,0)                       AS extra_runs             -- extras for the partnership
    FROM    ball_by_ball  bb
    LEFT JOIN batsman_scored bs
           ON bs.match_id   = bb.match_id
          AND bs.over_id    = bb.over_id
          AND bs.ball_id    = bb.ball_id
          AND bs.innings_no = bb.innings_no
    LEFT JOIN extra_runs    er
           ON er.match_id   = bb.match_id
          AND er.over_id    = bb.over_id
          AND er.ball_id    = bb.ball_id
          AND er.innings_no = bb.innings_no
),
partnership AS (
    /* 2.  Aggregate per match-pair – total partnership runs and individual contributions       */
    SELECT  match_id,
            player_low,
            player_high,
            SUM(batsman_runs + extra_runs)                                        AS partnership_runs,
            SUM(CASE WHEN striker = player_low  THEN batsman_runs ELSE 0 END)     AS low_player_runs,
            SUM(CASE WHEN striker = player_high THEN batsman_runs ELSE 0 END)     AS high_player_runs
    FROM    ball_data
    GROUP BY match_id, player_low, player_high
),
ranked AS (
    /* 3.  Keep only the partnership(s) that have the maximum runs in each match                */
    SELECT  p.*,
            MAX(partnership_runs) OVER (PARTITION BY match_id) AS max_for_match
    FROM    partnership p
)
SELECT  match_id,

        /* decide which player is player-1 as per the rules                                      */
        CASE
            WHEN high_player_runs > low_player_runs THEN player_high
            WHEN high_player_runs < low_player_runs THEN player_low
            /* equal individual scores – higher player_id comes first                           */
            WHEN player_high > player_low                THEN player_high
            ELSE                                               player_low
        END                                                   AS player1_id,

        CASE
            WHEN high_player_runs > low_player_runs THEN high_player_runs
            WHEN high_player_runs < low_player_runs THEN low_player_runs
            ELSE                                               high_player_runs   /* equal case */
        END                                                   AS player1_runs,

        CASE
            WHEN high_player_runs > low_player_runs THEN player_low
            WHEN high_player_runs < low_player_runs THEN player_high
            /* equal individual scores – lower player_id comes second                           */
            WHEN player_high > player_low                THEN player_low
            ELSE                                               player_high
        END                                                   AS player2_id,

        CASE
            WHEN high_player_runs > low_player_runs THEN low_player_runs
            WHEN high_player_runs < low_player_runs THEN high_player_runs
            ELSE                                               low_player_runs    /* equal case */
        END                                                   AS player2_runs,

        partnership_runs
FROM    ranked
WHERE   partnership_runs = max_for_match                -- only highest partnerships per match
ORDER BY match_id, player1_id;