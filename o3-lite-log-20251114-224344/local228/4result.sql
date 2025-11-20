WITH
-- total runs scored by every batsman in each season
season_runs AS (
    SELECT
        m.season_id,
        bb.striker            AS player_id,
        SUM(bs.runs_scored)   AS total_runs
    FROM batsman_scored  bs
    JOIN ball_by_ball    bb ON  bs.match_id  = bb.match_id
                           AND bs.over_id   = bb.over_id
                           AND bs.ball_id   = bb.ball_id
                           AND bs.innings_no= bb.innings_no
    JOIN match           m  ON bs.match_id  = m.match_id
    GROUP BY m.season_id, bb.striker
),

-- pick top-3 batsmen per season (ties broken by lower player_id)
top_batsmen AS (
    SELECT
        season_id,
        player_id,
        total_runs,
        ROW_NUMBER() OVER (
            PARTITION BY season_id
            ORDER BY total_runs DESC, player_id ASC
        ) AS rnk
    FROM season_runs
),

-- total wickets by every bowler in each season (exclude specific dismissal kinds)
season_wkts AS (
    SELECT
        m.season_id,
        bb.bowler           AS player_id,
        COUNT(*)            AS total_wkts
    FROM wicket_taken   w
    JOIN ball_by_ball   bb ON w.match_id   = bb.match_id
                          AND w.over_id    = bb.over_id
                          AND w.ball_id    = bb.ball_id
                          AND w.innings_no = bb.innings_no
    JOIN match          m  ON w.match_id   = m.match_id
    WHERE w.kind_out NOT IN ('run out', 'hit wicket', 'retired hurt')
    GROUP BY m.season_id, bb.bowler
),

-- pick top-3 bowlers per season (ties broken by lower player_id)
top_bowlers AS (
    SELECT
        season_id,
        player_id,
        total_wkts,
        ROW_NUMBER() OVER (
            PARTITION BY season_id
            ORDER BY total_wkts DESC, player_id ASC
        ) AS rnk
    FROM season_wkts
)

-- final pairing: batsman_1 with bowler_1, batsman_2 with bowler_2, etc.
SELECT
    b.season_id,
    b.player_id   AS batsman_id,
    b.total_runs,
    w.player_id   AS bowler_id,
    w.total_wkts
FROM   top_batsmen  b
JOIN   top_bowlers  w
       ON  b.season_id = w.season_id
       AND b.rnk       = w.rnk         -- match positions (1-to-1, 2-to-2, 3-to-3)
WHERE  b.rnk <= 3                      -- only top 3
ORDER BY
    b.season_id,
    b.rnk;