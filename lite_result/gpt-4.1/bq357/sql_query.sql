WITH union_reports AS (
  SELECT year, month, day, latitude, longitude, wind_speed
  FROM `bigquery-public-data.noaa_icoads.icoads_core_2005`
  WHERE wind_speed IS NOT NULL
  UNION ALL
  SELECT year, month, day, latitude, longitude, wind_speed
  FROM `bigquery-public-data.noaa_icoads.icoads_core_2006`
  WHERE wind_speed IS NOT NULL
  UNION ALL
  SELECT year, month, day, latitude, longitude, wind_speed
  FROM `bigquery-public-data.noaa_icoads.icoads_core_2007`
  WHERE wind_speed IS NOT NULL
  UNION ALL
  SELECT year, month, day, latitude, longitude, wind_speed
  FROM `bigquery-public-data.noaa_icoads.icoads_core_2008`
  WHERE wind_speed IS NOT NULL
  UNION ALL
  SELECT year, month, day, latitude, longitude, wind_speed
  FROM `bigquery-public-data.noaa_icoads.icoads_core_2009`
  WHERE wind_speed IS NOT NULL
  UNION ALL
  SELECT year, month, day, latitude, longitude, wind_speed
  FROM `bigquery-public-data.noaa_icoads.icoads_core_2010`
  WHERE wind_speed IS NOT NULL
  UNION ALL
  SELECT year, month, day, latitude, longitude, wind_speed
  FROM `bigquery-public-data.noaa_icoads.icoads_core_2011`
  WHERE wind_speed IS NOT NULL
  UNION ALL
  SELECT year, month, day, latitude, longitude, wind_speed
  FROM `bigquery-public-data.noaa_icoads.icoads_core_2012`
  WHERE wind_speed IS NOT NULL
  UNION ALL
  SELECT year, month, day, latitude, longitude, wind_speed
  FROM `bigquery-public-data.noaa_icoads.icoads_core_2013`
  WHERE wind_speed IS NOT NULL
  UNION ALL
  SELECT year, month, day, latitude, longitude, wind_speed
  FROM `bigquery-public-data.noaa_icoads.icoads_core_2014`
  WHERE wind_speed IS NOT NULL
  UNION ALL
  SELECT year, month, day, latitude, longitude, wind_speed
  FROM `bigquery-public-data.noaa_icoads.icoads_core_2015`
  WHERE wind_speed IS NOT NULL
),
daily_avg_wind AS (
  SELECT
    year,
    month,
    day,
    latitude,
    longitude,
    AVG(wind_speed) AS avg_wind_speed
  FROM union_reports
  GROUP BY year, month, day, latitude, longitude
)
SELECT
  year,
  month,
  day,
  latitude,
  longitude,
  avg_wind_speed
FROM daily_avg_wind
ORDER BY avg_wind_speed DESC
LIMIT 5