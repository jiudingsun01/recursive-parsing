WITH season_matches AS (
    SELECT match_id
    FROM match
    WHERE season_id = 5
),
player_runs_per_match AS (
    SELECT
        bb.striker   AS player_id,
        bb.match_id,
        SUM(bs.runs_scored) AS runs_in_match
    FROM ball_by_ball AS bb
    JOIN batsman_scored AS bs
      ON bb.match_id  = bs.match_id
     AND bb.over_id   = bs.over_id
     AND bb.ball_id   = bs.ball_id
     AND bb.innings_no = bs.innings_no
    WHERE bb.match_id IN (SELECT match_id FROM season_matches)
    GROUP BY bb.striker, bb.match_id
),
player_avg AS (
    SELECT
        player_id,
        SUM(runs_in_match) * 1.0 / COUNT(match_id) AS batting_average
    FROM player_runs_per_match
    GROUP BY player_id
)
SELECT
    p.player_name,
    ROUND(pa.batting_average, 4) AS batting_average
FROM player_avg AS pa
JOIN player AS p ON p.player_id = pa.player_id
ORDER BY pa.batting_average DESC
LIMIT 5;