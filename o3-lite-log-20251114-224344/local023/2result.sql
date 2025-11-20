WITH season_matches AS (
    SELECT match_id
    FROM match
    WHERE season_id = 5
),
player_runs AS (
    /* runs scored by each player in every match of season 5 */
    SELECT
        bbb.striker         AS player_id,
        bbb.match_id,
        SUM(bs.runs_scored) AS runs_in_match
    FROM ball_by_ball      AS bbb
    JOIN batsman_scored    AS bs
      ON bs.match_id  = bbb.match_id
     AND bs.over_id   = bbb.over_id
     AND bs.ball_id   = bbb.ball_id
     AND bs.innings_no= bbb.innings_no
    WHERE bbb.match_id IN (SELECT match_id FROM season_matches)
    GROUP BY bbb.striker, bbb.match_id
),
player_aggregate AS (
    /* total runs and matches played by each player in season 5 */
    SELECT
        player_id,
        SUM(runs_in_match)                           AS total_runs,
        COUNT(DISTINCT match_id)                     AS matches_played,
        1.0 * SUM(runs_in_match) / COUNT(DISTINCT match_id) AS avg_runs_per_match
    FROM player_runs
    GROUP BY player_id
)
SELECT
    p.player_name,
    ROUND(pa.avg_runs_per_match, 4) AS batting_average
FROM player_aggregate pa
JOIN player p
  ON p.player_id = pa.player_id
ORDER BY pa.avg_runs_per_match DESC
LIMIT 5;