WITH player_runs AS (
    -- total runs scored by every batsman in every match
    SELECT 
        bb.match_id,
        bb.striker           AS player_id,
        SUM(bs.runs_scored)  AS total_runs
    FROM ball_by_ball AS bb
    JOIN batsman_scored AS bs
      ON bb.match_id  = bs.match_id
     AND bb.over_id   = bs.over_id
     AND bb.ball_id   = bs.ball_id
     AND bb.innings_no = bs.innings_no
    GROUP BY bb.match_id, bb.striker
),
centuries_for_losing_side AS (
    SELECT 
        pr.match_id,
        pr.player_id,
        pr.total_runs,
        pm.team_id
    FROM player_runs AS pr
    JOIN player_match AS pm
      ON pr.match_id = pm.match_id
     AND pr.player_id = pm.player_id
    JOIN match AS m
      ON pr.match_id = m.match_id
    WHERE pr.total_runs >= 100                -- scored at least 100 runs
      AND m.match_winner IS NOT NULL          -- result produced a winner
      AND m.outcome_type = 'Result'
      AND pm.team_id <> m.match_winner        -- player’s team lost
)
SELECT DISTINCT p.player_name
FROM centuries_for_losing_side AS c
JOIN player AS p
  ON c.player_id = p.player_id
ORDER BY p.player_name;