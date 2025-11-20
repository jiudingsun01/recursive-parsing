WITH season5_matches AS (
    SELECT match_id
    FROM match
    WHERE season_id = 5
),
-- runs scored by every striker in every season-5 match
ball_runs AS (
    SELECT
        b.striker            AS player_id,
        b.match_id,
        SUM(bs.runs_scored)  AS runs_in_match
    FROM ball_by_ball  AS b
    JOIN batsman_scored AS bs
         ON  b.match_id  = bs.match_id
         AND b.over_id   = bs.over_id
         AND b.ball_id   = bs.ball_id
         AND b.innings_no= bs.innings_no
    WHERE b.match_id IN (SELECT match_id FROM season5_matches)
    GROUP BY b.striker, b.match_id
),
-- total runs and matches per player
player_stats AS (
    SELECT
        player_id,
        SUM(runs_in_match)                              AS total_runs,
        COUNT(DISTINCT match_id)                        AS matches_played,
        CAST(SUM(runs_in_match) AS REAL) /
        COUNT(DISTINCT match_id)                        AS avg_runs_per_match
    FROM ball_runs
    GROUP BY player_id
)
SELECT
    p.player_name,
    ROUND(ps.avg_runs_per_match, 4) AS batting_average
FROM player_stats ps
JOIN player p ON p.player_id = ps.player_id
ORDER BY ps.avg_runs_per_match DESC
LIMIT 5;