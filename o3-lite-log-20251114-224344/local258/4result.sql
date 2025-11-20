WITH deliveries AS (
    /* Every legal delivery bowled by a player together with the runs
       scored off the bat on that ball (extras are ignored here)       */
    SELECT
        bb.bowler                    AS bowler_id,
        bb.match_id,
        COUNT(*)                     AS balls_bowled,
        COALESCE(SUM(bs.runs_scored),0) AS runs_conceded
    FROM ball_by_ball AS bb
    LEFT JOIN batsman_scored AS bs
           ON  bb.match_id = bs.match_id
           AND bb.over_id  = bs.over_id
           AND bb.ball_id  = bs.ball_id
           AND bb.innings_no = bs.innings_no
    GROUP BY bb.bowler, bb.match_id
),
wickets AS (
    /* Wickets that are credited to the bowler (exclude run-outs and
       other dismissals not awarded to the bowler)                     */
    SELECT
        bb.bowler        AS bowler_id,
        wt.match_id,
        COUNT(*)         AS wkts_in_match
    FROM wicket_taken AS wt
    JOIN ball_by_ball AS bb
         ON  wt.match_id   = bb.match_id
         AND wt.over_id    = bb.over_id
         AND wt.ball_id    = bb.ball_id
         AND wt.innings_no = bb.innings_no
    WHERE LOWER(wt.kind_out) NOT LIKE '%run out%'
          AND LOWER(wt.kind_out) NOT IN ('retired hurt',
                                         'retired out',
                                         'obstructing the field')
    GROUP BY bb.bowler, wt.match_id
),
per_bowler AS (
    /* Aggregate balls, runs and wickets over all matches              */
    SELECT
        d.bowler_id,
        SUM(d.balls_bowled)                      AS total_balls,
        SUM(d.runs_conceded)                     AS total_runs,
        COALESCE(SUM(w.wkts_in_match),0)         AS total_wkts
    FROM deliveries d
    LEFT JOIN wickets w
           ON d.bowler_id = w.bowler_id
          AND d.match_id  = w.match_id
    GROUP BY d.bowler_id
),
best_spell AS (
    /* Find each bowler’s best match figures (most wickets, then least runs) */
    SELECT
        d.bowler_id,
        d.match_id,
        COALESCE(w.wkts_in_match,0)          AS wkts,
        d.runs_conceded,
        ROW_NUMBER() OVER (PARTITION BY d.bowler_id
                           ORDER BY COALESCE(w.wkts_in_match,0) DESC,
                                    d.runs_conceded ASC)        AS rn
    FROM deliveries d
    LEFT JOIN wickets w
           ON d.bowler_id = w.bowler_id
          AND d.match_id  = w.match_id
)
SELECT
    p.player_id,
    p.player_name,
    pb.total_wkts                               AS total_wickets,
    ROUND(CASE WHEN pb.total_balls > 0
               THEN (pb.total_runs * 6.0) / pb.total_balls
          END, 4)                               AS economy_rate,
    ROUND(CASE WHEN pb.total_wkts > 0
               THEN (pb.total_balls * 1.0) / pb.total_wkts
          END, 4)                               AS strike_rate,
    (SELECT CAST(bs.wkts AS TEXT) || '-' || CAST(bs.runs_conceded AS TEXT)
       FROM best_spell bs
      WHERE bs.bowler_id = pb.bowler_id
        AND bs.rn = 1)                          AS best_bowling
FROM per_bowler  pb
JOIN player p
  ON p.player_id = pb.bowler_id
ORDER BY total_wickets DESC,
         economy_rate ASC;