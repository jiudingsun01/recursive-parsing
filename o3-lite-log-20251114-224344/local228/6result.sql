WITH
/*-------------------------------------------------
1.  Runs scored by every batsman in every season
--------------------------------------------------*/
batsman_runs AS (
    SELECT 
        m.season_id,
        bb.striker                AS player_id,
        SUM(bs.runs_scored)       AS total_runs
    FROM batsman_scored  AS bs
    JOIN ball_by_ball    AS bb
         ON  bs.match_id   = bb.match_id
         AND bs.over_id    = bb.over_id
         AND bs.ball_id    = bb.ball_id
         AND bs.innings_no = bb.innings_no
    JOIN match           AS m
         ON m.match_id = bs.match_id
    GROUP BY m.season_id, bb.striker
),
/*-------------------------------------------------
2.  Keep TOP-3 batsmen per season (tie-break: smaller player_id)
--------------------------------------------------*/
top_batsmen AS (
    SELECT
        season_id,
        player_id,
        total_runs,
        ROW_NUMBER() OVER (
              PARTITION BY season_id
              ORDER BY total_runs DESC, player_id ASC
        ) AS rk
    FROM batsman_runs
),
batsmen3 AS (
    SELECT *
    FROM top_batsmen
    WHERE rk <= 3
),

/*-------------------------------------------------
3.  Wickets taken by every bowler in every season
    (exclude run-out, hit-wicket, retired-hurt)
--------------------------------------------------*/
bowler_wkts AS (
    SELECT
        m.season_id,
        bb.bowler           AS player_id,
        COUNT(*)            AS wickets
    FROM wicket_taken  AS wt
    JOIN ball_by_ball  AS bb
         ON  wt.match_id   = bb.match_id
         AND wt.over_id    = bb.over_id
         AND wt.ball_id    = bb.ball_id
         AND wt.innings_no = bb.innings_no
    JOIN match         AS m
         ON m.match_id = wt.match_id
    WHERE wt.kind_out NOT IN ('run out', 'hit wicket', 'retired hurt')
    GROUP BY m.season_id, bb.bowler
),
/*-------------------------------------------------
4.  Keep TOP-3 bowlers per season (tie-break: smaller player_id)
--------------------------------------------------*/
top_bowlers AS (
    SELECT
        season_id,
        player_id,
        wickets,
        ROW_NUMBER() OVER (
              PARTITION BY season_id
              ORDER BY wickets DESC, player_id ASC
        ) AS rk
    FROM bowler_wkts
),
bowlers3 AS (
    SELECT *
    FROM top_bowlers
    WHERE rk <= 3
)

/*-------------------------------------------------
5.  Pair up Batsman-1 with Bowler-1, etc., for every season
--------------------------------------------------*/
SELECT
    b.season_id,
    b.player_id      AS batsman_id,
    b.total_runs     AS total_runs,
    w.player_id      AS bowler_id,
    w.wickets        AS total_wickets
FROM  batsmen3  AS b
LEFT JOIN bowlers3 AS w
       ON  w.season_id = b.season_id
       AND w.rk        = b.rk          -- pair rank-1 with rank-1, etc.
ORDER BY
    b.season_id,
    b.rk;