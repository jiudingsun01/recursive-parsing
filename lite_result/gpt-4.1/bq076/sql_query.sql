SELECT 
  EXTRACT(MONTH FROM date) AS month,
  COUNT(*) AS motor_vehicle_theft_count
FROM `bigquery-public-data.chicago_crime.crime`
WHERE year = 2016
  AND primary_type = 'MOTOR VEHICLE THEFT'
GROUP BY month
ORDER BY motor_vehicle_theft_count DESC
LIMIT 1