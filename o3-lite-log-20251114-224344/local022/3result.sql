WITH player_runs AS (
    /* total runs scored by each batsman in every match */
    SELECT
        bb.match_id,
        bb.striker            AS player_id,
        SUM(bs.runs_scored)   AS total_runs
    FROM ball_by_ball  AS bb
    JOIN batsman_scored AS bs
         ON  bb.match_id   = bs.match_id
         AND bb.over_id    = bs.over_id
         AND bb.ball_id    = bs.ball_id
         AND bb.innings_no = bs.innings_no
    GROUP BY bb.match_id, bb.striker
),
centurions AS (
    /* players who made at least 100 runs in a match */
    SELECT *
    FROM player_runs
    WHERE total_runs >= 100
),
losing_side_centurions AS (
    SELECT DISTINCT
           pl.player_name
    FROM   centurions    AS c
    JOIN   player_match  AS pm
           ON pm.match_id = c.match_id
          AND pm.player_id = c.player_id
    JOIN   match         AS m
           ON m.match_id = c.match_id
    JOIN   player        AS pl
           ON pl.player_id = c.player_id
    /* keep only those playing for the side that lost */
    WHERE  pm.team_id <> m.match_winner
           AND m.match_winner IS NOT NULL
           AND m.outcome_type = 'Result'
)
SELECT DISTINCT player_name
FROM   losing_side_centurions;