WITH player_runs AS (
    /* Runs scored by every player in every match */
    SELECT
        bb.match_id,
        bb.striker               AS player_id,
        SUM(bs.runs_scored)      AS total_runs,
        MIN(pm.team_id)          AS team_id          -- team for which the player appeared in this match
    FROM ball_by_ball   AS bb
    JOIN batsman_scored AS bs
         ON  bs.match_id  = bb.match_id
         AND bs.over_id   = bb.over_id
         AND bs.ball_id   = bb.ball_id
         AND bs.innings_no= bb.innings_no
    JOIN player_match   AS pm
         ON  pm.match_id = bb.match_id
         AND pm.player_id= bb.striker
    GROUP BY bb.match_id, bb.striker
),
centuries_lost AS (
    /* Centuries made for the side that eventually lost the match */
    SELECT
        pr.match_id,
        pr.player_id
    FROM player_runs pr
    JOIN match m
         ON m.match_id = pr.match_id
    WHERE pr.total_runs >= 100               -- scored at least 100 runs
      AND m.match_winner IS NOT NULL         -- match had a winner
      AND m.match_winner <> pr.team_id       -- player's team did NOT win
)
SELECT DISTINCT p.player_name
FROM centuries_lost cl
JOIN player p
     ON p.player_id = cl.player_id
ORDER BY p.player_name;