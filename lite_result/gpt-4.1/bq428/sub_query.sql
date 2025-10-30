WITH player_period_points AS (
  SELECT
    team_market,
    player_id,
    season,
    SUM(points_scored) AS total_points
  FROM
    `bigquery-public-data.ncaa_basketball.mbb_pbp_sr`
  WHERE
    tournament = 'NCAA'
    AND period = 2
    AND season BETWEEN 2010 AND 2018
    AND player_id IS NOT NULL
    AND team_market IS NOT NULL
    AND points_scored IS NOT NULL
  GROUP BY
    team_market,
    player_id,
    season
  HAVING
    SUM(points_scored) >= 15
),
distinct_players_per_market AS (
  SELECT
    team_market,
    player_id
  FROM
    player_period_points
  GROUP BY
    team_market,
    player_id
),
count_players_per_market AS (
  SELECT
    team_market,
    COUNT(DISTINCT player_id) AS player_count
  FROM
    distinct_players_per_market
  GROUP BY
    team_market
)
SELECT
  team_market,
  player_count
FROM
  count_players_per_market
ORDER BY
  player_count DESC
LIMIT 5