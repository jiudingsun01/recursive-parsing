WITH
/*------------------- 1. Runs scored by every batsman in every season -------------------*/
batsman_runs AS (
    SELECT
        m.season_id,
        bb.striker          AS player_id,
        SUM(bs.runs_scored) AS runs
    FROM batsman_scored AS bs
    JOIN ball_by_ball  AS bb  USING (match_id, over_id, ball_id, innings_no)
    JOIN match         AS m   USING (match_id)
    GROUP BY m.season_id, bb.striker
),
/*------------- 2. Keep top-3 batsmen per season (tie-break: smaller player_id) ----------*/
top_batsmen AS (
    SELECT
        season_id,
        player_id,
        runs,
        ROW_NUMBER() OVER (
            PARTITION BY season_id
            ORDER BY runs DESC, player_id ASC
        ) AS rn
    FROM batsman_runs
),
/*---------------- 3. Wickets taken by every bowler in every season ----------------------*/
bowler_wkts AS (
    SELECT
        m.season_id,
        bb.bowler      AS player_id,
        COUNT(*)       AS wickets
    FROM wicket_taken AS wt
    JOIN ball_by_ball AS bb
         USING (match_id, over_id, ball_id, innings_no)
    JOIN match AS m   USING (match_id)
    WHERE wt.kind_out NOT IN ('run out','hit wicket','retired hurt')
    GROUP BY m.season_id, bb.bowler
),
/*------------- 4. Keep top-3 bowlers per season (tie-break: smaller player_id) ----------*/
top_bowlers AS (
    SELECT
        season_id,
        player_id,
        wickets,
        ROW_NUMBER() OVER (
            PARTITION BY season_id
            ORDER BY wickets DESC, player_id ASC
        ) AS rn
    FROM bowler_wkts
)
/*----------------- 5. Pair batsmen and bowlers of the same rank -------------------------*/
SELECT
    b.season_id                       AS season_id,
    b.player_id                       AS batsman_id,
    b.runs                            AS total_runs,
    w.player_id                       AS bowler_id,
    w.wickets                         AS total_wickets,
    b.rn                              AS rank_within_season
FROM   top_batsmen AS b
JOIN   top_bowlers AS w
       ON  b.season_id = w.season_id
       AND b.rn        = w.rn
WHERE  b.rn <= 3               -- keep only the top three pairs
ORDER BY b.season_id, b.rn;