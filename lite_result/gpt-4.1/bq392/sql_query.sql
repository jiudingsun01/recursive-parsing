SELECT 
  FORMAT_DATE('%Y-%m-%d', DATE(CONCAT(year, '-', mo, '-', da))) AS date,
  temp AS average_temperature
FROM `bigquery-public-data.noaa_gsod.gsod2009`
WHERE stn = '723758'
  AND year = '2009'
  AND mo = '10'
ORDER BY temp DESC
LIMIT 3