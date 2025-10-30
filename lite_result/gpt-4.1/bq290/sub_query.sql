SELECT
  g.date,
  s.country,
  g.temp,
  g.max,
  g.min
FROM
  `bigquery-public-data.noaa_gsod.gsod2023` g
JOIN
  `bigquery-public-data.noaa_gsod.stations` s
ON
  g.stn = s.usaf AND g.wban = s.wban
WHERE
  g.date BETWEEN DATE('2023-10-01') AND DATE('2023-10-31')
  AND s.country IN ('US', 'UK')
  AND g.temp IS NOT NULL AND g.temp != 999.9
  AND g.max IS NOT NULL AND g.max != 999.9
  AND g.min IS NOT NULL AND g.min != 999.9