WITH player_runs AS (
    -- total runs scored by every batsman in every match
    SELECT  b.match_id,
            b.striker           AS player_id,
            SUM(bs.runs_scored) AS total_runs
    FROM   ball_by_ball     b
    JOIN   batsman_scored   bs
           ON  b.match_id  = bs.match_id
           AND b.over_id   = bs.over_id
           AND b.ball_id   = bs.ball_id
           AND b.innings_no = bs.innings_no
    GROUP BY b.match_id, b.striker
),
centuries AS (
    -- keep only those with 100 or more runs in that match
    SELECT match_id, player_id
    FROM   player_runs
    WHERE  total_runs >= 100
),
lost_centuries AS (
    -- among the centurions, keep those whose team lost the match
    SELECT c.player_id
    FROM   centuries     c
    JOIN   player_match  pm  ON pm.match_id = c.match_id
                             AND pm.player_id = c.player_id
    JOIN   match         m   ON m.match_id = c.match_id
    WHERE  pm.team_id <> m.match_winner          -- their team lost
          AND m.match_winner IS NOT NULL         -- winner exists
)
SELECT DISTINCT p.player_name
FROM   lost_centuries lc
JOIN   player p ON p.player_id = lc.player_id;