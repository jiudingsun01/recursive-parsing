WITH
-- 1. How many matches each player has appeared in
matches_played AS (
    SELECT
        player_id,
        COUNT(DISTINCT match_id) AS matches_played
    FROM player_match
    GROUP BY player_id
),

-- 2. Runs a player scores in every (player, match) pair
runs_per_player_match AS (
    SELECT
        bb.match_id,
        bb.striker      AS player_id,
        SUM(bs.runs_scored) AS runs_in_match
    FROM ball_by_ball   AS bb
    JOIN batsman_scored AS bs
      ON bb.match_id   = bs.match_id
     AND bb.over_id    = bs.over_id
     AND bb.ball_id    = bs.ball_id
     AND bb.innings_no = bs.innings_no
    GROUP BY
        bb.match_id,
        bb.striker
),

-- 3. Total career runs for every player
total_runs AS (
    SELECT
        player_id,
        SUM(runs_in_match) AS total_runs
    FROM runs_per_player_match
    GROUP BY player_id
),

-- 4. Average runs per match for every player
player_avg AS (
    SELECT
        pl.player_id,
        pl.country_name,
        COALESCE(tr.total_runs, 0)           AS total_runs,
        mp.matches_played,
        CAST(COALESCE(tr.total_runs, 0) AS FLOAT) / mp.matches_played AS avg_runs_per_match
    FROM matches_played mp
    LEFT JOIN total_runs tr   ON mp.player_id = tr.player_id
    JOIN player       pl      ON pl.player_id = mp.player_id
),

-- 5. Country-level average of those player averages
country_avg AS (
    SELECT
        country_name,
        AVG(avg_runs_per_match) AS country_batting_average
    FROM player_avg
    GROUP BY country_name
)

-- 6. Top 5 countries
SELECT
    country_name,
    ROUND(country_batting_average, 4) AS country_batting_average
FROM country_avg
ORDER BY country_batting_average DESC
LIMIT 5;