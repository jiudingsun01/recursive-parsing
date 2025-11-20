WITH ball_details AS (
    /* ------------------------------------------------------------------
       Pick every delivery and collect everything that contributes to a
       partnership: the two batsmen at the wicket, the runs they scored
       off the bat and the runs coming from extras.
    ------------------------------------------------------------------ */
    SELECT  b.match_id,
            b.innings_no,
            b.over_id,
            b.ball_id,
            b.striker,
            b.non_striker,
            /* an unordered pair for the partnership                           */
            CASE WHEN b.striker < b.non_striker THEN b.striker ELSE b.non_striker END AS player_a,
            CASE WHEN b.striker < b.non_striker THEN b.non_striker ELSE b.striker END AS player_b,
            COALESCE(s.runs_scored,0)  AS bat_runs,
            COALESCE(e.extra_runs,0)   AS extra_runs
    FROM    ball_by_ball            AS b
    LEFT JOIN batsman_scored        AS s
           ON s.match_id   = b.match_id
          AND s.over_id    = b.over_id
          AND s.ball_id    = b.ball_id
          AND s.innings_no = b.innings_no
    LEFT JOIN extra_runs            AS e
           ON e.match_id   = b.match_id
          AND e.over_id    = b.over_id
          AND e.ball_id    = b.ball_id
          AND e.innings_no = b.innings_no
),

seq AS (
    /* ------------------------------------------------------------------
       Give every delivery two sequence numbers:
       1) within the innings (seq_all)
       2) within the innings AND the current pair of batsmen (seq_pair)
       The difference of the two numbers stays constant while the same
       pair bats together, thus defining one partnership segment.
    ------------------------------------------------------------------ */
    SELECT  bd.*,
            ROW_NUMBER() OVER (PARTITION BY bd.match_id, bd.innings_no
                               ORDER BY bd.over_id, bd.ball_id)                       AS seq_all,
            ROW_NUMBER() OVER (PARTITION BY bd.match_id, bd.innings_no,
                                           bd.player_a, bd.player_b
                               ORDER BY bd.over_id, bd.ball_id)                       AS seq_pair
    FROM    ball_details AS bd
),

partnership_raw AS (
    /* ------------------------------------------------------------------
       Aggregate every continuous stand of the same pair (grp_num).
    ------------------------------------------------------------------ */
    SELECT  match_id,
            innings_no,
            player_a,
            player_b,
            (seq_all - seq_pair)                                            AS grp_num,
            SUM(CASE WHEN striker = player_a THEN bat_runs ELSE 0 END)      AS runs_a,
            SUM(CASE WHEN striker = player_b THEN bat_runs ELSE 0 END)      AS runs_b,
            SUM(bat_runs + extra_runs)                                      AS partnership_runs
    FROM    seq
    GROUP BY match_id, innings_no, player_a, player_b, grp_num
),

partnership_clean AS (
    /* ------------------------------------------------------------------
       Re-order the two players as required by the task specifications.
    ------------------------------------------------------------------ */
    SELECT  match_id,
            CASE
                 WHEN (runs_a > runs_b)
                      OR (runs_a = runs_b AND player_a > player_b)
                 THEN player_a ELSE player_b END                            AS player1_id,
            CASE
                 WHEN (runs_a > runs_b)
                      OR (runs_a = runs_b AND player_a > player_b)
                 THEN runs_a ELSE runs_b END                                AS player1_score,
            CASE
                 WHEN (runs_a > runs_b)
                      OR (runs_a = runs_b AND player_a > player_b)
                 THEN player_b ELSE player_a END                            AS player2_id,
            CASE
                 WHEN (runs_a > runs_b)
                      OR (runs_a = runs_b AND player_a > player_b)
                 THEN runs_b ELSE runs_a END                                AS player2_score,
            partnership_runs
    FROM    partnership_raw
),

best_per_match AS (
    /* ------------------------------------------------------------------
       Highest partnership total for every match.
    ------------------------------------------------------------------ */
    SELECT  match_id,
            MAX(partnership_runs) AS max_partnership
    FROM    partnership_clean
    GROUP BY match_id
)

SELECT  pc.match_id,
        pc.player1_id,
        pc.player1_score,
        pc.player2_id,
        pc.player2_score,
        pc.partnership_runs
FROM    partnership_clean AS pc
JOIN    best_per_match    AS bm
      ON bm.match_id = pc.match_id
     AND bm.max_partnership = pc.partnership_runs
ORDER BY pc.match_id, pc.player1_id, pc.player2_id;