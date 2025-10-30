SELECT
  year,
  month,
  AVG(air_temperature) AS avg_air_temperature,
  AVG(wetbulb_temperature) AS avg_wetbulb_temperature,
  AVG(dewpoint_temperature) AS avg_dewpoint_temperature,
  AVG(sea_surface_temp) AS avg_sea_surface_temperature
FROM (
  SELECT year, month, air_temperature, wetbulb_temperature, dewpoint_temperature, sea_surface_temp
  FROM `bigquery-public-data.noaa_icoads.icoads_core_2010`
  UNION ALL
  SELECT year, month, air_temperature, wetbulb_temperature, dewpoint_temperature, sea_surface_temp
  FROM `bigquery-public-data.noaa_icoads.icoads_core_2011`
  UNION ALL
  SELECT year, month, air_temperature, wetbulb_temperature, dewpoint_temperature, sea_surface_temp
  FROM `bigquery-public-data.noaa_icoads.icoads_core_2012`
  UNION ALL
  SELECT year, month, air_temperature, wetbulb_temperature, dewpoint_temperature, sea_surface_temp
  FROM `bigquery-public-data.noaa_icoads.icoads_core_2013`
  UNION ALL
  SELECT year, month, air_temperature, wetbulb_temperature, dewpoint_temperature, sea_surface_temp
  FROM `bigquery-public-data.noaa_icoads.icoads_core_2014`
)
GROUP BY year, month
ORDER BY year, month