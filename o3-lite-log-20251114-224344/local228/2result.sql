WITH batsman_totals AS (
    /* total runs for every batsman in every season */
    SELECT  m.season_id,
            bb.striker                 AS player_id,
            SUM(bs.runs_scored)        AS total_runs
    FROM    batsman_scored  bs
    JOIN    ball_by_ball    bb
           ON  bb.match_id   = bs.match_id
           AND bb.over_id    = bs.over_id
           AND bb.ball_id    = bs.ball_id
           AND bb.innings_no = bs.innings_no
    JOIN    match           m
           ON m.match_id = bs.match_id
    GROUP BY m.season_id, bb.striker
),
batsman_ranked AS (
    /* rank batsmen within every season */
    SELECT  season_id,
            player_id,
            total_runs,
            ROW_NUMBER() OVER (PARTITION BY season_id
                               ORDER BY total_runs DESC, player_id ASC) AS rnk
    FROM    batsman_totals
),
top_batsmen AS (
    SELECT *
    FROM   batsman_ranked
    WHERE  rnk <= 3
),

bowler_totals AS (
    /* total wickets for every bowler in every season – 
       exclude run-out, hit-wicket, retired-hurt */
    SELECT  m.season_id,
            bb.bowler              AS player_id,
            COUNT(*)               AS total_wickets
    FROM    wicket_taken   wt
    JOIN    ball_by_ball   bb
           ON  bb.match_id   = wt.match_id
           AND bb.over_id    = wt.over_id
           AND bb.ball_id    = wt.ball_id
           AND bb.innings_no = wt.innings_no
    JOIN    match          m
           ON m.match_id = wt.match_id
    WHERE   wt.kind_out NOT IN ('run out', 'hit wicket', 'retired hurt')
    GROUP BY m.season_id, bb.bowler
),
bowler_ranked AS (
    /* rank bowlers within every season */
    SELECT  season_id,
            player_id,
            total_wickets,
            ROW_NUMBER() OVER (PARTITION BY season_id
                               ORDER BY total_wickets DESC, player_id ASC) AS rnk
    FROM    bowler_totals
),
top_bowlers AS (
    SELECT *
    FROM   bowler_ranked
    WHERE  rnk <= 3
)

/* pair batsmen & bowlers by matching ranks */
SELECT  tb.season_id                           AS season_id,
        tb.player_id                           AS batsman_id,
        bp.player_name                         AS batsman_name,
        tb.total_runs                          AS total_runs,
        tl.player_id                           AS bowler_id,
        lp.player_name                         AS bowler_name,
        tl.total_wickets                       AS total_wickets
FROM    top_batsmen  tb
JOIN    top_bowlers  tl
       ON  tb.season_id = tl.season_id
       AND tb.rnk       = tl.rnk         -- pair rank-1 with rank-1, etc.
JOIN    player bp  ON bp.player_id = tb.player_id
JOIN    player lp  ON lp.player_id = tl.player_id
ORDER BY tb.season_id,
         tb.rnk;