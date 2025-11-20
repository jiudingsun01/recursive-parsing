WITH
-- 1.  Season reference
matches AS (
    SELECT match_id,
           season_id
    FROM   match
),

-- 2.  Total runs scored by every batsman in each season
batsman_agg AS (
    SELECT   m.season_id,
             bb.striker           AS player_id,
             SUM(bs.runs_scored)  AS total_runs
    FROM     batsman_scored   bs
    JOIN     ball_by_ball     bb
           ON bb.match_id   = bs.match_id
          AND bb.over_id    = bs.over_id
          AND bb.ball_id    = bs.ball_id
          AND bb.innings_no = bs.innings_no
    JOIN     matches          m
           ON m.match_id = bs.match_id
    GROUP BY m.season_id,
             bb.striker
),

-- 3.  Pick top-3 batsmen per season (ties → smaller player_id)
batsman_top AS (
    SELECT season_id,
           player_id,
           total_runs,
           ROW_NUMBER() OVER (PARTITION BY season_id
                              ORDER BY total_runs DESC, player_id ASC) AS rnk
    FROM   batsman_agg
),

-- 4.  Total wickets taken by every bowler in each season
bowler_agg AS (
    SELECT   m.season_id,
             bb.bowler         AS player_id,
             COUNT(*)          AS total_wkts
    FROM     wicket_taken wt
    JOIN     ball_by_ball bb
           ON bb.match_id   = wt.match_id
          AND bb.over_id    = wt.over_id
          AND bb.ball_id    = wt.ball_id
          AND bb.innings_no = wt.innings_no
    JOIN     matches m
           ON m.match_id = wt.match_id
    WHERE    wt.kind_out NOT IN ('run out', 'hit wicket', 'retired hurt')
    GROUP BY m.season_id,
             bb.bowler
),

-- 5.  Pick top-3 bowlers per season (ties → smaller player_id)
bowler_top AS (
    SELECT season_id,
           player_id,
           total_wkts,
           ROW_NUMBER() OVER (PARTITION BY season_id
                              ORDER BY total_wkts DESC, player_id ASC) AS rnk
    FROM   bowler_agg
)

-- 6.  Pair top batsmen & bowlers (rank-wise) and list results
SELECT  b.season_id,
        b.player_id AS batsman_id,
        b.total_runs,
        w.player_id AS bowler_id,
        w.total_wkts
FROM    batsman_top b
JOIN    bowler_top w
      ON w.season_id = b.season_id
     AND w.rnk       = b.rnk
WHERE   b.rnk <= 3        -- keep only ranks 1-3
ORDER BY b.season_id,
         b.rnk;