WITH season_matches AS (
    SELECT match_id
    FROM match
    WHERE season_id = 5
),
player_runs AS (
    SELECT
        bb.striker AS player_id,
        bb.match_id,
        SUM(bs.runs_scored) AS runs_in_match
    FROM batsman_scored bs
    JOIN ball_by_ball bb
         ON bs.match_id   = bb.match_id
        AND bs.over_id    = bb.over_id
        AND bs.ball_id    = bb.ball_id
        AND bs.innings_no = bb.innings_no
    JOIN season_matches sm
         ON bb.match_id = sm.match_id
    GROUP BY bb.striker, bb.match_id
),
player_totals AS (
    SELECT
        player_id,
        SUM(runs_in_match)                        AS total_runs,
        COUNT(DISTINCT match_id)                  AS matches_played,
        1.0 * SUM(runs_in_match) / COUNT(DISTINCT match_id) AS avg_runs_per_match
    FROM player_runs
    GROUP BY player_id
)
SELECT
    p.player_name,
    ROUND(pt.avg_runs_per_match, 4) AS batting_average
FROM player_totals pt
JOIN player p ON p.player_id = pt.player_id
ORDER BY batting_average DESC
LIMIT 5;