SELECT
  CONCAT(gsod.year, '-', LPAD(gsod.mo, 2, '0'), '-', LPAD(gsod.da, 2, '0')) AS date,
  gsod.temp AS temperature_celsius,
  CASE
    WHEN gsod.prcp = 99.99 OR gsod.prcp = 0.0 THEN NULL
    ELSE ROUND(gsod.prcp / 10.0, 2)
  END AS precipitation_cm,
  CASE
    WHEN SAFE_CAST(gsod.wdsp AS FLOAT64) = 999.9 THEN NULL
    ELSE ROUND(SAFE_CAST(gsod.wdsp AS FLOAT64) * 0.514444, 2)
  END AS wind_speed_mps
FROM `bigquery-public-data.noaa_gsod.gsod2019` gsod
JOIN `bigquery-public-data.noaa_gsod.stations` stn
  ON gsod.stn = stn.usaf
  AND gsod.wban = stn.wban
WHERE
  gsod.year = '2019'
  AND CAST(CONCAT(gsod.year, '-', gsod.mo, '-', gsod.da) AS DATE) BETWEEN DATE('2019-01-01') AND DATE('2019-03-31')
  AND LOWER(stn.name) LIKE '%rochester%'
ORDER BY date