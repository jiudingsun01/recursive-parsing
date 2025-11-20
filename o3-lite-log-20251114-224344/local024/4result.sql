WITH player_total_runs AS (
    /* total runs scored by each player across all matches */
    SELECT
        bb.striker               AS player_id,
        SUM(bs.runs_scored)      AS total_runs
    FROM batsman_scored AS bs
    JOIN ball_by_ball  AS bb
         ON  bs.match_id   = bb.match_id
         AND bs.over_id    = bb.over_id
         AND bs.ball_id    = bb.ball_id
         AND bs.innings_no = bb.innings_no
    GROUP BY bb.striker
),
player_matches AS (
    /* how many matches each player appeared in */
    SELECT
        player_id,
        COUNT(DISTINCT match_id) AS matches_played
    FROM player_match
    GROUP BY player_id
),
player_avg AS (
    /* each player’s average runs per match */
    SELECT
        pl.player_id,
        pl.country_name,
        1.0 * COALESCE(r.total_runs,0) / m.matches_played  AS avg_runs_per_match
    FROM player          AS pl
    JOIN player_matches  AS m  ON pl.player_id = m.player_id
    LEFT JOIN player_total_runs AS r ON pl.player_id = r.player_id
),
country_avg AS (
    /* average of the player-averages for every country */
    SELECT
        country_name,
        AVG(avg_runs_per_match) AS country_batting_avg
    FROM player_avg
    GROUP BY country_name
)
SELECT
    country_name,
    ROUND(country_batting_avg,4) AS country_batting_avg
FROM country_avg
ORDER BY country_batting_avg DESC
LIMIT 5;