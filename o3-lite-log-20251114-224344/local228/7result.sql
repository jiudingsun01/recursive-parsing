WITH
/* ----------  total runs for every batsman in every season  ---------- */
batsman_runs AS (
    SELECT
        m.season_id,
        bb.striker                 AS player_id,
        SUM(bs.runs_scored)        AS total_runs
    FROM batsman_scored  bs
    JOIN ball_by_ball    bb
         ON  bs.match_id  = bb.match_id
         AND bs.over_id   = bb.over_id
         AND bs.ball_id   = bb.ball_id
         AND bs.innings_no= bb.innings_no
    JOIN match           m
         ON  m.match_id   = bs.match_id
    GROUP BY m.season_id, bb.striker
),
/* rank batsmen per season (ties: higher runs first, then smaller id) */
batsman_ranked AS (
    SELECT
        season_id,
        player_id,
        total_runs,
        ROW_NUMBER() OVER (
            PARTITION BY season_id
            ORDER BY total_runs DESC, player_id
        ) AS rnk
    FROM batsman_runs
),
/* ----------  total wickets for every bowler in every season  ---------- */
bowler_wkts AS (
    SELECT
        m.season_id,
        bb.bowler                 AS player_id,
        COUNT(*)                  AS total_wkts
    FROM wicket_taken   w
    JOIN match          m
         ON  m.match_id = w.match_id
    JOIN ball_by_ball   bb
         ON  w.match_id = bb.match_id
         AND w.over_id  = bb.over_id
         AND w.ball_id  = bb.ball_id
    /* exclude the unwanted dismissal kinds */
    WHERE w.kind_out NOT IN ('run out','hit wicket','retired hurt')
    GROUP BY m.season_id, bb.bowler
),
/* rank bowlers per season (ties: higher wickets first, then smaller id) */
bowler_ranked AS (
    SELECT
        season_id,
        player_id,
        total_wkts,
        ROW_NUMBER() OVER (
            PARTITION BY season_id
            ORDER BY total_wkts DESC, player_id
        ) AS rnk
    FROM bowler_wkts
),
/* ----------  pair batsmen & bowlers with the same rank  ---------- */
paired AS (
    SELECT
        b.season_id,
        b.rnk,
        b.player_id  AS batsman_id,
        b.total_runs,
        bw.player_id AS bowler_id,
        bw.total_wkts
    FROM batsman_ranked b
    JOIN bowler_ranked bw
          ON b.season_id = bw.season_id
         AND b.rnk       = bw.rnk
    WHERE b.rnk <= 3         -- keep only top-3 ranks
)
SELECT
    season_id,
    batsman_id,
    total_runs   AS batsman_total_runs,
    bowler_id,
    total_wkts   AS bowler_total_wickets
FROM paired
ORDER BY season_id, rnk;