WITH season5_matches AS (
    SELECT match_id
    FROM match
    WHERE season_id = 5
),
player_runs AS (
    SELECT 
        bb.striker AS player_id,
        SUM(bs.runs_scored) AS total_runs
    FROM batsman_scored bs
    JOIN ball_by_ball bb
         ON bb.match_id  = bs.match_id 
        AND bb.over_id   = bs.over_id
        AND bb.ball_id   = bs.ball_id
        AND bb.innings_no = bs.innings_no
    WHERE bs.match_id IN (SELECT match_id FROM season5_matches)
    GROUP BY bb.striker
),
player_matches AS (
    SELECT 
        player_id,
        COUNT(DISTINCT match_id) AS matches_played
    FROM player_match
    WHERE match_id IN (SELECT match_id FROM season5_matches)
    GROUP BY player_id
),
batting_average AS (
    SELECT
        pr.player_id,
        (pr.total_runs * 1.0) / pm.matches_played AS avg_runs_per_match
    FROM player_runs pr
    JOIN player_matches pm
        ON pr.player_id = pm.player_id
)
SELECT 
    pl.player_name,
    ROUND(ba.avg_runs_per_match, 4) AS batting_average
FROM batting_average ba
JOIN player pl
    ON pl.player_id = ba.player_id
ORDER BY batting_average DESC
LIMIT 5;