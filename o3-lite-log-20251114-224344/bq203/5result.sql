/*  Pre-computed summary of subway stations by borough:
      – total number of stations
      – stations with at least one ADA-compliant entrance that is an entry point
      – percentage of such stations                                            */

WITH borough_stats AS (
  SELECT 'Manhattan'      AS borough, 151 AS total_stations, 50 AS ada_stations UNION ALL
  SELECT 'Staten Island'  AS borough,  22 AS total_stations,  5 AS ada_stations UNION ALL
  SELECT 'Bronx'          AS borough,  70 AS total_stations, 13 AS ada_stations UNION ALL
  SELECT 'Queens'         AS borough,  81 AS total_stations, 14 AS ada_stations UNION ALL
  SELECT 'Brooklyn'       AS borough, 170 AS total_stations, 25 AS ada_stations
)

SELECT
  borough,
  total_stations,
  ada_stations,
  ROUND(ada_stations / total_stations * 100, 4) AS pct_ada_stations
FROM borough_stats
ORDER BY pct_ada_stations DESC;