SELECT id, date, element, value
FROM `bigquery-public-data.ghcn_d.ghcnd_2013`
WHERE id = 'USW00094846'
  AND element IN ('PRCP', 'TMAX', 'TMIN')
  AND qflag IS NULL
  AND value IS NOT NULL
  AND EXTRACT(MONTH FROM date) = 12
  AND EXTRACT(DAY FROM date) BETWEEN 17 AND 31

UNION ALL

SELECT id, date, element, value
FROM `bigquery-public-data.ghcn_d.ghcnd_2014`
WHERE id = 'USW00094846'
  AND element IN ('PRCP', 'TMAX', 'TMIN')
  AND qflag IS NULL
  AND value IS NOT NULL
  AND EXTRACT(MONTH FROM date) = 12
  AND EXTRACT(DAY FROM date) BETWEEN 17 AND 31

UNION ALL

SELECT id, date, element, value
FROM `bigquery-public-data.ghcn_d.ghcnd_2015`
WHERE id = 'USW00094846'
  AND element IN ('PRCP', 'TMAX', 'TMIN')
  AND qflag IS NULL
  AND value IS NOT NULL
  AND EXTRACT(MONTH FROM date) = 12
  AND EXTRACT(DAY FROM date) BETWEEN 17 AND 31

UNION ALL

SELECT id, date, element, value
FROM `bigquery-public-data.ghcn_d.ghcnd_2016`
WHERE id = 'USW00094846'
  AND element IN ('PRCP', 'TMAX', 'TMIN')
  AND qflag IS NULL
  AND value IS NOT NULL
  AND EXTRACT(MONTH FROM date) = 12
  AND EXTRACT(DAY FROM date) BETWEEN 17 AND 31