SELECT
  country_name,
  ROUND(SAFE_DIVIDE(cumulative_recovered, cumulative_confirmed) * 100, 4) AS recovery_rate_percentage
FROM
  `bigquery-public-data.covid19_open_data.covid19_open_data`
WHERE
  date = '2020-05-10'
  AND aggregation_level = 0                              -- country level
  AND cumulative_confirmed > 50000                       -- only countries with > 50k confirmed cases
  AND cumulative_recovered IS NOT NULL                   -- ensure recovery data is available
ORDER BY
  recovery_rate_percentage DESC
LIMIT 3;