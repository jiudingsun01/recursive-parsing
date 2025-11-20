WITH batsman_runs AS (
    /* total runs scored by every batsman in every season            */
    SELECT   m.season_id,
             bb.striker                               AS player_id,
             SUM(bs.runs_scored)                      AS total_runs
    FROM     batsman_scored  AS bs
    JOIN     ball_by_ball    AS bb
                 ON  bs.match_id   = bb.match_id
                 AND bs.over_id    = bb.over_id
                 AND bs.ball_id    = bb.ball_id
                 AND bs.innings_no = bb.innings_no
    JOIN     match           AS m
                 ON  m.match_id    = bs.match_id
    GROUP BY m.season_id ,
             bb.striker
),
top_batsmen AS (
    /* rank batsmen within every season by total runs (ties→smaller id) */
    SELECT  season_id,
            player_id,
            total_runs,
            ROW_NUMBER() OVER (PARTITION BY season_id
                               ORDER BY total_runs DESC, player_id ASC) AS rnk
    FROM    batsman_runs
),
batsmen3 AS (
    /* keep only top–3 batsmen per season */
    SELECT * 
    FROM   top_batsmen
    WHERE  rnk <= 3
),
bowler_wkts AS (
    /* wickets taken by every bowler in every season (exclude some kinds) */
    SELECT   m.season_id,
             bb.bowler                              AS player_id,
             COUNT(*)                               AS total_wkts
    FROM     wicket_taken  AS wt
    JOIN     ball_by_ball  AS bb
                 ON  wt.match_id   = bb.match_id
                 AND wt.over_id    = bb.over_id
                 AND wt.ball_id    = bb.ball_id
                 AND wt.innings_no = bb.innings_no
    JOIN     match         AS m
                 ON  m.match_id    = wt.match_id
    WHERE    LOWER(wt.kind_out) NOT IN ('run out','hit wicket','retired hurt')
    GROUP BY m.season_id ,
             bb.bowler
),
top_bowlers AS (
    /* rank bowlers within every season by wickets (ties→smaller id) */
    SELECT  season_id,
            player_id,
            total_wkts,
            ROW_NUMBER() OVER (PARTITION BY season_id
                               ORDER BY total_wkts DESC, player_id ASC) AS rnk
    FROM    bowler_wkts
),
bowlers3 AS (
    /* keep only top–3 bowlers per season */
    SELECT * 
    FROM   top_bowlers
    WHERE  rnk <= 3
),
paired AS (
    /* pair batsman-rank with bowler-rank inside the same season */
    SELECT  b.season_id,
            b.rnk,
            b.player_id      AS batsman_id,
            b.total_runs,
            bl.player_id     AS bowler_id,
            bl.total_wkts
    FROM    batsmen3  AS b
    JOIN    bowlers3  AS bl
           ON  b.season_id = bl.season_id
           AND b.rnk       = bl.rnk
)
SELECT  pbd.season_id,
        pb.player_name  AS batsman_name,
        pbd.total_runs,
        pl.player_name  AS bowler_name,
        pbd.total_wkts
FROM    paired        AS pbd
JOIN    player  AS pb ON pb.player_id = pbd.batsman_id
JOIN    player  AS pl ON pl.player_id = pbd.bowler_id
ORDER BY pbd.season_id, pbd.rnk;