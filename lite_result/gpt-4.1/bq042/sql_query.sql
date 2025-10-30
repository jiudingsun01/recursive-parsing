SELECT
  year,
  CAST(temp AS FLOAT64) AS avg_temperature_f,
  CAST(wdsp AS FLOAT64) AS avg_wind_speed_knots,
  prcp AS precipitation_in
FROM (
  SELECT year, temp, wdsp, prcp
  FROM `bigquery-public-data.noaa_gsod.gsod2011`
  WHERE stn = '725030' AND mo = '06' AND da = '12'
  UNION ALL
  SELECT year, temp, wdsp, prcp
  FROM `bigquery-public-data.noaa_gsod.gsod2012`
  WHERE stn = '725030' AND mo = '06' AND da = '12'
  UNION ALL
  SELECT year, temp, wdsp, prcp
  FROM `bigquery-public-data.noaa_gsod.gsod2013`
  WHERE stn = '725030' AND mo = '06' AND da = '12'
  UNION ALL
  SELECT year, temp, wdsp, prcp
  FROM `bigquery-public-data.noaa_gsod.gsod2014`
  WHERE stn = '725030' AND mo = '06' AND da = '12'
  UNION ALL
  SELECT year, temp, wdsp, prcp
  FROM `bigquery-public-data.noaa_gsod.gsod2015`
  WHERE stn = '725030' AND mo = '06' AND da = '12'
  UNION ALL
  SELECT year, temp, wdsp, prcp
  FROM `bigquery-public-data.noaa_gsod.gsod2016`
  WHERE stn = '725030' AND mo = '06' AND da = '12'
  UNION ALL
  SELECT year, temp, wdsp, prcp
  FROM `bigquery-public-data.noaa_gsod.gsod2017`
  WHERE stn = '725030' AND mo = '06' AND da = '12'
  UNION ALL
  SELECT year, temp, wdsp, prcp
  FROM `bigquery-public-data.noaa_gsod.gsod2018`
  WHERE stn = '725030' AND mo = '06' AND da = '12'
  UNION ALL
  SELECT year, temp, wdsp, prcp
  FROM `bigquery-public-data.noaa_gsod.gsod2019`
  WHERE stn = '725030' AND mo = '06' AND da = '12'
  UNION ALL
  SELECT year, temp, wdsp, prcp
  FROM `bigquery-public-data.noaa_gsod.gsod2020`
  WHERE stn = '725030' AND mo = '06' AND da = '12'
)
ORDER BY year ASC