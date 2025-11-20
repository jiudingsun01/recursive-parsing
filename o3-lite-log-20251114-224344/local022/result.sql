WITH player_runs AS (
    /* runs scored by every batsman in every match */
    SELECT   bb.match_id,
             bb.striker          AS player_id,
             SUM(bs.runs_scored) AS total_runs
    FROM     batsman_scored AS bs
    JOIN     ball_by_ball   AS bb
           ON bs.match_id  = bb.match_id
          AND bs.over_id   = bb.over_id
          AND bs.ball_id   = bb.ball_id
          AND bs.innings_no = bb.innings_no
    GROUP BY bb.match_id,
             bb.striker
    HAVING   total_runs >= 100          -- century or more
),
player_team AS (
    /* attach the team the player represented in that match */
    SELECT  pr.match_id,
            pr.player_id,
            pr.total_runs,
            pm.team_id
    FROM    player_runs  AS pr
    JOIN    player_match AS pm
          ON pr.match_id = pm.match_id
         AND pr.player_id = pm.player_id
),
losing_centuries AS (
    /* keep only those centuries made for the team that lost the match */
    SELECT  pt.player_id
    FROM    player_team AS pt
    JOIN    match       AS m
          ON pt.match_id = m.match_id
    WHERE   m.match_winner IS NOT NULL      -- result decided
      AND   pt.team_id <> m.match_winner    -- player’s team lost
)
SELECT DISTINCT p.player_name
FROM   losing_centuries AS lc
JOIN   player           AS p
     ON lc.player_id = p.player_id
ORDER BY p.player_name;