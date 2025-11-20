WITH season5_matches AS (
    SELECT match_id
    FROM match
    WHERE season_id = 5
),
player_runs AS (
    SELECT
        bb.striker AS player_id,
        SUM(bs.runs_scored) AS total_runs
    FROM ball_by_ball AS bb
    JOIN batsman_scored AS bs
      ON bb.match_id  = bs.match_id
     AND bb.over_id   = bs.over_id
     AND bb.ball_id   = bs.ball_id
     AND bb.innings_no = bs.innings_no
    JOIN season5_matches AS sm
      ON bb.match_id = sm.match_id
    GROUP BY bb.striker
),
matches_played AS (
    SELECT
        pm.player_id,
        COUNT(DISTINCT pm.match_id) AS matches_played
    FROM player_match AS pm
    JOIN season5_matches AS sm
      ON pm.match_id = sm.match_id
    GROUP BY pm.player_id
),
avg_runs AS (
    SELECT
        pr.player_id,
        pr.total_runs,
        mp.matches_played,
        CAST(pr.total_runs AS FLOAT) / mp.matches_played AS avg_runs_per_match
    FROM player_runs AS pr
    JOIN matches_played AS mp
      ON pr.player_id = mp.player_id
)
SELECT
    p.player_name,
    ROUND(a.avg_runs_per_match, 4) AS batting_average
FROM avg_runs AS a
JOIN player AS p
  ON a.player_id = p.player_id
ORDER BY batting_average DESC
LIMIT 5;