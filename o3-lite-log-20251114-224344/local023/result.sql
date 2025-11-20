WITH season_matches AS (
    SELECT match_id
    FROM match
    WHERE season_id = 5
),
player_runs AS (
    /* runs scored by every player in every match of season 5 */
    SELECT
        bb.striker            AS player_id,
        bs.match_id,
        SUM(bs.runs_scored)   AS runs_in_match
    FROM batsman_scored bs
    JOIN ball_by_ball bb
         ON  bs.match_id   = bb.match_id
         AND bs.over_id    = bb.over_id
         AND bs.ball_id    = bb.ball_id
         AND bs.innings_no = bb.innings_no
    WHERE bs.match_id IN (SELECT match_id FROM season_matches)
    GROUP BY bb.striker, bs.match_id
),
player_average AS (
    /* average (mean) runs per match for every player */
    SELECT
        player_id,
        AVG(CAST(runs_in_match AS REAL)) AS batting_average
    FROM player_runs
    GROUP BY player_id
)
SELECT
    p.player_name,
    ROUND(pa.batting_average, 4) AS batting_average
FROM player_average pa
JOIN player p ON p.player_id = pa.player_id
ORDER BY pa.batting_average DESC, p.player_name
LIMIT 5;