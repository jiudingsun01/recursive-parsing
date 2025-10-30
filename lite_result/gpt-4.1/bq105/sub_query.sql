SELECT
  a.state_name,
  a.year_of_crash,
  COUNT(*) AS distracted_accident_count
FROM (
  SELECT
    acc.state_number,
    acc.state_name,
    acc.year_of_crash,
    acc.consecutive_number
  FROM `bigquery-public-data.nhtsa_traffic_fatalities.accident_2015` acc
  JOIN `bigquery-public-data.nhtsa_traffic_fatalities.distract_2015` dist
    ON acc.state_number = dist.state_number
    AND acc.consecutive_number = dist.consecutive_number
  WHERE dist.driver_distracted_by_name NOT IN ('Not Distracted', 'Unknown if Distracted', 'Not Reported')
  UNION ALL
  SELECT
    acc.state_number,
    acc.state_name,
    acc.year_of_crash,
    acc.consecutive_number
  FROM `bigquery-public-data.nhtsa_traffic_fatalities.accident_2016` acc
  JOIN `bigquery-public-data.nhtsa_traffic_fatalities.distract_2016` dist
    ON acc.state_number = dist.state_number
    AND acc.consecutive_number = dist.consecutive_number
  WHERE dist.driver_distracted_by_name NOT IN ('Not Distracted', 'Unknown if Distracted', 'Not Reported')
) a
GROUP BY a.state_name, a.year_of_crash
ORDER BY a.year_of_crash, a.state_name