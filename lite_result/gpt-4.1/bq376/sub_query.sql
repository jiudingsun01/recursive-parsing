SELECT
  b.neighborhood,
  COUNT(DISTINCT s.station_id) AS num_stations,
  COUNT(DISTINCT i.unique_key) AS num_incidents
FROM `bigquery-public-data.san_francisco_neighborhoods.boundaries` b
LEFT JOIN `bigquery-public-data.san_francisco_bikeshare.bikeshare_station_info` s
  ON ST_WITHIN(s.station_geom, b.neighborhood_geom)
LEFT JOIN `bigquery-public-data.san_francisco_sfpd_incidents.sfpd_incidents` i
  ON ST_WITHIN(ST_GEOGPOINT(i.longitude, i.latitude), b.neighborhood_geom)
GROUP BY b.neighborhood
ORDER BY b.neighborhood