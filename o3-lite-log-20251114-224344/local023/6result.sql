WITH season_matches AS (
    SELECT match_id
    FROM match
    WHERE season_id = 5
),
player_runs_per_match AS (
    /* Runs scored by every striker in each match of season 5 */
    SELECT 
        bb.striker   AS player_id,
        bb.match_id,
        SUM(bs.runs_scored) AS runs_in_match
    FROM ball_by_ball AS bb
    JOIN batsman_scored AS bs
      ON bb.match_id   = bs.match_id
     AND bb.over_id    = bs.over_id
     AND bb.ball_id    = bs.ball_id
     AND bb.innings_no = bs.innings_no
    WHERE bb.match_id IN (SELECT match_id FROM season_matches)
    GROUP BY bb.striker, bb.match_id
),
player_totals AS (
    /* Aggregate total runs and number of matches for every player */
    SELECT
        player_id,
        SUM(runs_in_match)              AS total_runs,
        COUNT(DISTINCT match_id)        AS matches_played
    FROM player_runs_per_match
    GROUP BY player_id
)
SELECT
    pl.player_name,
    ROUND(1.0 * pt.total_runs / pt.matches_played, 4) AS batting_average
FROM player_totals AS pt
JOIN player AS pl
  ON pt.player_id = pl.player_id
ORDER BY batting_average DESC
LIMIT 5;