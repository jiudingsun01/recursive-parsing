WITH
/* every legal delivery with runs off the bat */
ball_runs AS (
    SELECT  b.match_id,
            b.innings_no,
            b.over_id,
            b.ball_id,
            b.bowler,                       -- the bowler of the delivery
            COALESCE(s.runs_scored,0) AS runs_scored
    FROM   ball_by_ball       AS b
    LEFT JOIN batsman_scored  AS s
           ON  s.match_id   = b.match_id
           AND s.innings_no = b.innings_no
           AND s.over_id    = b.over_id
           AND s.ball_id    = b.ball_id
),
/* balls on which a bowler-credited wicket fell (ignore run-outs etc.) */
wickets_by_ball AS (
    SELECT  b.bowler,
            b.match_id,
            b.innings_no,
            b.over_id,
            b.ball_id
    FROM   wicket_taken  AS w
    JOIN   ball_by_ball  AS b
           ON  b.match_id   = w.match_id
           AND b.innings_no = w.innings_no
           AND b.over_id    = w.over_id
           AND b.ball_id    = w.ball_id
    WHERE  LOWER(w.kind_out) NOT IN ('run out','retired hurt')   -- dismissals NOT credited to the bowler
),
/* total balls and runs (off the bat) conceded by each bowler */
total_balls_runs AS (
    SELECT  bowler,
            COUNT(*)                       AS balls_bowled,
            SUM(runs_scored)               AS runs_conceded
    FROM    ball_runs
    GROUP BY bowler
),
/* total wickets for each bowler */
total_wickets AS (
    SELECT  bowler,
            COUNT(*) AS wickets
    FROM    wickets_by_ball
    GROUP BY bowler
),
/* per-match figures (needed for ‘best bowling’) */
match_stats AS (
    SELECT  br.bowler,
            br.match_id,
            SUM(br.runs_scored)                                       AS runs_conceded,
            SUM(CASE WHEN wb.bowler IS NOT NULL THEN 1 ELSE 0 END)    AS wickets
    FROM    ball_runs        AS br
    LEFT JOIN wickets_by_ball AS wb
           ON wb.bowler      = br.bowler
          AND wb.match_id    = br.match_id
          AND wb.innings_no  = br.innings_no
          AND wb.over_id     = br.over_id
          AND wb.ball_id     = br.ball_id
    GROUP BY br.bowler, br.match_id
),
/* choose the bowler’s best match: most wickets, then least runs */
best_bowling_row AS (
    SELECT  bowler,
            wickets,
            runs_conceded,
            ROW_NUMBER() OVER (PARTITION BY bowler
                               ORDER BY wickets DESC,
                                        runs_conceded ASC,
                                        match_id) AS rn
    FROM    match_stats
),
best_bowling AS (
    SELECT  bowler,
            (wickets || '-' || runs_conceded) AS best_bowling
    FROM    best_bowling_row
    WHERE   rn = 1
)
SELECT  p.player_id,
        p.player_name,
        COALESCE(tw.wickets,0)                                            AS total_wickets,
        ROUND(tr.runs_conceded * 6.0 / NULLIF(tr.balls_bowled,0), 4)      AS economy_rate,
        ROUND(tr.balls_bowled * 1.0 / NULLIF(tw.wickets,0), 4)            AS strike_rate,
        best.best_bowling
FROM    total_balls_runs  AS tr
JOIN    player            AS p   ON p.player_id = tr.bowler
LEFT JOIN total_wickets   AS tw  ON tw.bowler   = tr.bowler
LEFT JOIN best_bowling    AS best ON best.bowler = tr.bowler
ORDER BY total_wickets DESC,
         economy_rate ASC,
         p.player_name;