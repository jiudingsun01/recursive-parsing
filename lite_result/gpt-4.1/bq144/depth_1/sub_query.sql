SELECT
  g.season,
  g.label,
  g.team_seed,
  g.team_school_ncaa,
  g.opponent_seed,
  g.opponent_school_ncaa,
  -- Team pace and efficiency metrics
  t.poss_40min AS team_poss_40min,
  t.pace_rating AS team_pace_rating,
  t.pace_rank AS team_pace_rank,
  t.pts_100poss AS team_pts_100poss,
  t.efficiency_rating AS team_efficiency_rating,
  t.efficiency_rank AS team_efficiency_rank,
  -- Opponent pace and efficiency metrics
  o.poss_40min AS opponent_poss_40min,
  o.pace_rating AS opponent_pace_rating,
  o.pace_rank AS opponent_pace_rank,
  o.pts_100poss AS opponent_pts_100poss,
  o.efficiency_rating AS opponent_efficiency_rating,
  o.efficiency_rank AS opponent_efficiency_rank
FROM `revursing-parsing.temp_recursive_parser.multitable_subquery_depth_0_20251030_012643_a6e8eb11` g
LEFT JOIN `data-to-insights.ncaa.feature_engineering` t
  ON g.season = t.season AND g.team_school_ncaa = t.team
LEFT JOIN `data-to-insights.ncaa.feature_engineering` o
  ON g.season = o.season AND g.opponent_school_ncaa = o.team