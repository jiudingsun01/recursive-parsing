SELECT 
  g.season,
  g.round,
  g.days_from_epoch,
  g.game_date,
  g.day,
  g.win_seed,
  g.win_region,
  g.win_market,
  g.win_name,
  g.win_alias,
  g.win_team_id,
  g.win_school_ncaa,
  g.win_code_ncaa,
  g.win_kaggle_team_id,
  g.win_pts,
  g.lose_seed,
  g.lose_region,
  g.lose_market,
  g.lose_name,
  g.lose_alias,
  g.lose_team_id,
  g.lose_school_ncaa,
  g.lose_code_ncaa,
  g.lose_kaggle_team_id,
  g.lose_pts,
  g.num_ot,
  g.academic_year
FROM `bigquery-public-data.ncaa_basketball.mbb_historical_tournament_games` g
JOIN `revursing-parsing.temp_recursive_parser.multitable_subquery_depth_6_20251030_012522_82644d96` tm
  ON g.win_market = tm.team_market OR g.lose_market = tm.team_market
WHERE g.season BETWEEN 2010 AND 2018