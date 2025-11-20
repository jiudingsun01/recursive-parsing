SELECT
  country_name,
  ROUND(SAFE_DIVIDE(cumulative_recovered, cumulative_confirmed) * 100, 4) AS recovery_rate_percent
FROM
  `bigquery-public-data.covid19_open_data.covid19_open_data`
WHERE
  date = '2020-05-10'
  AND aggregation_level = 0                    -- keeps only country–level rows
  AND cumulative_confirmed > 50000             -- countries with >50,000 confirmed cases
  AND cumulative_recovered IS NOT NULL         -- need recovered data to compute rate
ORDER BY
  recovery_rate_percent DESC
LIMIT 3;