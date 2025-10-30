SELECT
  year,
  month,
  motor_theft_count
FROM (
  SELECT
    year,
    EXTRACT(MONTH FROM date) AS month,
    COUNT(*) AS motor_theft_count,
    ROW_NUMBER() OVER (PARTITION BY year ORDER BY COUNT(*) DESC) AS rn
  FROM `bigquery-public-data.chicago_crime.crime`
  WHERE
    primary_type = 'MOTOR VEHICLE THEFT'
    AND year BETWEEN 2010 AND 2016
  GROUP BY year, month
)
WHERE rn = 1
ORDER BY year