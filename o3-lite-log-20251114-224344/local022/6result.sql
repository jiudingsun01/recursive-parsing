WITH player_runs AS (
    /* 1. Runs scored by every batsman in each match */
    SELECT
        bb.match_id,
        bb.striker           AS player_id,
        SUM(bs.runs_scored)  AS total_runs
    FROM ball_by_ball  AS bb
    JOIN batsman_scored AS bs
         ON  bb.match_id   = bs.match_id
         AND bb.over_id    = bs.over_id
         AND bb.ball_id    = bs.ball_id
         AND bb.innings_no = bs.innings_no
    GROUP BY bb.match_id, bb.striker
    HAVING total_runs >= 100                  -- at least 100 runs
),
player_team AS (
    /* 2. Identify the team for which each player appeared in that match */
    SELECT
        pr.match_id,
        pr.player_id,
        pm.team_id,
        pr.total_runs
    FROM player_runs  AS pr
    JOIN player_match AS pm
         ON  pr.match_id = pm.match_id
         AND pr.player_id = pm.player_id
),
lost_centuries AS (
    /* 3. Keep only those performances where the player's team lost the match */
    SELECT
        pt.player_id,
        pt.match_id
    FROM player_team AS pt
    JOIN match       AS m
         ON pt.match_id = m.match_id
    WHERE m.match_winner IS NOT NULL          -- match had a definite winner
      AND pt.team_id <> m.match_winner        -- player's team did not win
)
SELECT DISTINCT p.player_name
FROM lost_centuries AS lc
JOIN player        AS p
     ON lc.player_id = p.player_id;