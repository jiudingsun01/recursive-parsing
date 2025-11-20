WITH ball_data AS (           -- every legal delivery with runs-off-bat and if a bowler’s wicket fell
    SELECT  bb.bowler,
            bb.match_id,
            COALESCE(bs.runs_scored,0)                    AS runs_off_bat,
            CASE                                           -- wicket credited to bowler?
                 WHEN wt.match_id IS NOT NULL THEN 1
                 ELSE 0
            END                                           AS is_wicket
    FROM   ball_by_ball AS bb
    LEFT JOIN batsman_scored AS bs
           ON bs.match_id = bb.match_id
          AND bs.over_id  = bb.over_id
          AND bs.ball_id  = bb.ball_id
          AND bs.innings_no = bb.innings_no
    LEFT JOIN wicket_taken AS wt                         -- ignore run-outs (not credited to bowler)
           ON wt.match_id = bb.match_id
          AND wt.over_id  = bb.over_id
          AND wt.ball_id  = bb.ball_id
          AND wt.innings_no = bb.innings_no
          AND wt.kind_out <> 'run out'
),

bowler_totals AS (        -- career aggregates
    SELECT  bowler,
            SUM(is_wicket)             AS total_wickets,
            COUNT(*)                   AS total_balls,
            SUM(runs_off_bat)          AS total_runs
    FROM    ball_data
    GROUP BY bowler
),

best_bowling AS (         -- best spell (most wkts, then least runs)
    SELECT  bowler,
            wickets_in_match,
            runs_in_match
    FROM (
        SELECT  bowler,
                match_id,
                SUM(is_wicket)                      AS wickets_in_match,
                SUM(runs_off_bat)                   AS runs_in_match,
                ROW_NUMBER() OVER (
                    PARTITION BY bowler
                    ORDER BY SUM(is_wicket) DESC,   -- most wickets
                             SUM(runs_off_bat) ASC  -- then fewest runs
                )                                   AS rn
        FROM    ball_data
        GROUP BY bowler, match_id
    )
    WHERE rn = 1
),

final_stats AS (
    SELECT  bt.bowler,
            bt.total_wickets,
            ROUND( (bt.total_runs * 6.0) / bt.total_balls , 4)        AS economy_rate,
            CASE WHEN bt.total_wickets > 0
                 THEN ROUND( (bt.total_balls * 1.0) / bt.total_wickets , 4)
            END                                                       AS strike_rate,
            (bb.wickets_in_match || '-' || bb.runs_in_match)          AS best_bowling
    FROM    bowler_totals  AS bt
    JOIN    best_bowling   AS bb
           ON bb.bowler = bt.bowler
)

SELECT  p.player_name  AS bowler_name,
        fs.total_wickets,
        fs.economy_rate,
        fs.strike_rate,
        fs.best_bowling
FROM    final_stats AS fs
JOIN    player      AS p
       ON p.player_id = fs.bowler
ORDER BY fs.total_wickets DESC,
         fs.economy_rate ASC;