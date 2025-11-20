WITH ball_runs AS (
    /* add the runs scored (0 if missing) to every ball */
    SELECT  bb.match_id,
            bb.striker,
            bb.non_striker,
            /* keep the two batsmen of the ball in a fixed (low , high) order */
            CASE WHEN bb.striker < bb.non_striker THEN bb.striker ELSE bb.non_striker END  AS player_low,
            CASE WHEN bb.striker > bb.non_striker THEN bb.striker ELSE bb.non_striker END  AS player_high,
            COALESCE(bs.runs_scored , 0)                                                AS runs_scored
    FROM   ball_by_ball      bb
    LEFT JOIN batsman_scored bs
           ON  bb.match_id   = bs.match_id
           AND bb.over_id    = bs.over_id
           AND bb.ball_id    = bs.ball_id
           AND bb.innings_no = bs.innings_no
),
/* partnership totals for every (match , pair of players)              */
partnership AS (
    SELECT  match_id,
            player_low,
            player_high,
            SUM(runs_scored)                                                          AS partnership_runs,
            SUM(CASE WHEN striker = player_low  THEN runs_scored ELSE 0 END)          AS low_player_runs,
            SUM(CASE WHEN striker = player_high THEN runs_scored ELSE 0 END)          AS high_player_runs
    FROM    ball_runs
    GROUP BY match_id , player_low , player_high
),
/* reorder the two players so that the one with the higher individual
   score is shown first (ties broken by higher player-id)               */
reordered AS (
    SELECT  match_id,
            CASE
                 WHEN low_player_runs  > high_player_runs                       THEN player_low
                 WHEN high_player_runs > low_player_runs                        THEN player_high
                 /* scores equal – choose the batsman with the higher id first */
                 ELSE player_high
            END                                                                 AS player1_id,
            CASE
                 WHEN low_player_runs  > high_player_runs THEN low_player_runs
                 WHEN high_player_runs > low_player_runs THEN high_player_runs
                 ELSE high_player_runs
            END                                                                 AS player1_runs,
            CASE
                 WHEN low_player_runs  > high_player_runs THEN player_high
                 WHEN high_player_runs > low_player_runs THEN player_low
                 ELSE player_low
            END                                                                 AS player2_id,
            CASE
                 WHEN low_player_runs  > high_player_runs THEN high_player_runs
                 WHEN high_player_runs > low_player_runs THEN low_player_runs
                 ELSE low_player_runs
            END                                                                 AS player2_runs,
            partnership_runs
    FROM    partnership
),
/* maximum partnership runs achieved in every match */
max_partnership AS (
    SELECT  match_id ,
            MAX(partnership_runs) AS max_runs
    FROM    reordered
    GROUP BY match_id
)
/* take every partnership that reached that maximum (ties possible) */
SELECT  r.match_id,
        r.player1_id ,
        r.player1_runs ,
        r.player2_id ,
        r.player2_runs ,
        r.partnership_runs AS total_partnership_runs
FROM    reordered      r
JOIN    max_partnership m
          ON m.match_id = r.match_id
         AND m.max_runs = r.partnership_runs
ORDER BY r.match_id, r.player1_id, r.player2_id;