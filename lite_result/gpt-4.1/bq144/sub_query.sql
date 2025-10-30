SELECT season,
       round,
       game_date,
       'win' AS label,
       win_seed AS team_seed,
       win_school_ncaa AS team_school_ncaa,
       win_pts AS team_points,
       lose_seed AS opponent_seed,
       lose_school_ncaa AS opponent_school_ncaa,
       lose_pts AS opponent_points
FROM `data-to-insights.ncaa.mbb_historical_tournament_games`
WHERE season >= 2014

UNION ALL

SELECT season,
       round,
       game_date,
       'loss' AS label,
       lose_seed AS team_seed,
       lose_school_ncaa AS team_school_ncaa,
       lose_pts AS team_points,
       win_seed AS opponent_seed,
       win_school_ncaa AS opponent_school_ncaa,
       win_pts AS opponent_points
FROM `data-to-insights.ncaa.mbb_historical_tournament_games`
WHERE season >= 2014

UNION ALL

SELECT season,
       round,
       game_date,
       label,
       seed AS team_seed,
       school_ncaa AS team_school_ncaa,
       points AS team_points,
       opponent_seed,
       opponent_school_ncaa,
       opponent_points
FROM `data-to-insights.ncaa.2018_tournament_results`
WHERE season >= 2014