WITH player_runs AS (
    /* Runs scored by every batsman in each match */
    SELECT
        bb.match_id,
        bb.striker                AS player_id,
        SUM(bs.runs_scored)       AS runs
    FROM batsman_scored AS bs
    JOIN ball_by_ball  AS bb
         ON  bs.match_id  = bb.match_id
         AND bs.over_id   = bb.over_id
         AND bs.ball_id   = bb.ball_id
         AND bs.innings_no = bb.innings_no
    GROUP BY bb.match_id, bb.striker
),
pairs AS (
    /* Every distinct pair (player_id smaller first) for the same match with total partnership runs */
    SELECT
        pr1.match_id,
        pr1.player_id AS p1,
        pr1.runs      AS r1,
        pr2.player_id AS p2,
        pr2.runs      AS r2,
        pr1.runs + pr2.runs AS partnership_runs
    FROM player_runs AS pr1
    JOIN player_runs AS pr2
         ON pr1.match_id   = pr2.match_id
        AND pr1.player_id < pr2.player_id
),
max_partnership AS (
    /* Highest partnership total for every match */
    SELECT
        match_id,
        MAX(partnership_runs) AS max_runs
    FROM pairs
    GROUP BY match_id
),
top_pairs AS (
    /* Keep only pairs that reach the maximum for their match */
    SELECT p.*
    FROM pairs AS p
    JOIN max_partnership AS m
      ON p.match_id = m.match_id
     AND p.partnership_runs = m.max_runs
)
SELECT
    match_id,
    /* Determine player1 / player2 according to the rules */
    CASE
        WHEN r1 > r2 THEN p1
        WHEN r2 > r1 THEN p2
        ELSE CASE WHEN p1 > p2 THEN p1 ELSE p2 END
    END AS player1_id,
    CASE
        WHEN r1 > r2 THEN r1
        WHEN r2 > r1 THEN r2
        ELSE r1                -- r1 = r2 here
    END AS player1_runs,
    CASE
        WHEN r1 > r2 THEN p2
        WHEN r2 > r1 THEN p1
        ELSE CASE WHEN p1 > p2 THEN p2 ELSE p1 END
    END AS player2_id,
    CASE
        WHEN r1 > r2 THEN r2
        WHEN r2 > r1 THEN r1
        ELSE r2                -- r1 = r2 here
    END AS player2_runs,
    partnership_runs
FROM top_pairs
ORDER BY match_id, partnership_runs DESC, player1_id;