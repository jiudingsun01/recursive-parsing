WITH pair_runs AS (
    /* 1.  Runs for every unordered pair of batsmen, ball by ball            */
    /*     player_low  <  player_high is used to keep the pair unordered     */
    SELECT
        b.match_id,
        CASE WHEN b.striker < b.non_striker THEN b.striker ELSE b.non_striker END AS player_low,
        CASE WHEN b.striker > b.non_striker THEN b.striker ELSE b.non_striker END AS player_high,

        /* runs scored by each player while this pair was together            */
        SUM(
            CASE 
                WHEN b.striker < b.non_striker THEN bs.runs_scored 
                ELSE 0 
            END
        )                                                     AS runs_low,

        SUM(
            CASE 
                WHEN b.striker > b.non_striker THEN bs.runs_scored 
                ELSE 0 
            END
        )                                                     AS runs_high,

        /* total partnership runs (batsman runs only)                         */
        SUM(bs.runs_scored)                                   AS partnership_runs
    FROM ball_by_ball  AS b
    JOIN batsman_scored AS bs
      ON  b.match_id   = bs.match_id
      AND b.over_id    = bs.over_id
      AND b.ball_id    = bs.ball_id
      AND b.innings_no = bs.innings_no
    GROUP BY
        b.match_id,
        player_low,
        player_high
),

/* 2.  Maximum partnership runs for every match                               */
match_max AS (
    SELECT match_id,
           MAX(partnership_runs) AS max_partnership
    FROM   pair_runs
    GROUP BY match_id
),

/* 3.  Keep only the pair(s) that achieved that maximum in each match         */
best_pairs AS (
    SELECT p.*
    FROM   pair_runs p
    JOIN   match_max m
      ON   p.match_id = m.match_id
     AND   p.partnership_runs = m.max_partnership
),

/* 4.  Orient the pair:                                                       */
/*     - player1 is the one with the higher individual score in the partnership*/
/*     - if scores tie, higher player_id becomes player1                      */
oriented AS (
    SELECT
        match_id,

        CASE
            WHEN runs_low  > runs_high                     THEN player_low
            WHEN runs_high > runs_low                      THEN player_high
            /* scores equal – choose higher id as player1 */
            ELSE player_high
        END                                                AS player1_id,

        CASE
            WHEN runs_low  > runs_high                     THEN player_high
            WHEN runs_high > runs_low                      THEN player_low
            /* scores equal – lower id becomes player2    */
            ELSE player_low
        END                                                AS player2_id,

        CASE
            WHEN runs_low  > runs_high                     THEN runs_low
            WHEN runs_high > runs_low                      THEN runs_high
            ELSE runs_high        /* equal scores */
        END                                                AS player1_score,

        CASE
            WHEN runs_low  > runs_high                     THEN runs_high
            WHEN runs_high > runs_low                      THEN runs_low
            ELSE runs_low         /* equal scores */
        END                                                AS player2_score,

        partnership_runs
    FROM best_pairs
)

/* 5.  Final required output                                                  */
SELECT
    match_id,
    player1_id   AS player1,
    player1_score,
    player2_id   AS player2,
    player2_score,
    partnership_runs AS total_partnership_runs
FROM oriented
ORDER BY match_id, player1 DESC, player2 DESC;