SELECT
  state_name,
  COUNTIF(
    (LOWER(atmospheric_conditions_1_name) = 'rain' OR LOWER(atmospheric_conditions_2_name) = 'rain')
  ) AS rainy_accidents,
  COUNTIF(
    (LOWER(atmospheric_conditions_1_name) = 'clear' OR LOWER(atmospheric_conditions_2_name) = 'clear')
  ) AS clear_accidents
FROM
  `bigquery-public-data.nhtsa_traffic_fatalities.accident_2016`
WHERE
  year_of_crash = 2016
  AND day_of_week IN (1, 7)
GROUP BY
  state_name
ORDER BY
  state_name