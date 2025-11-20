-- Top 3 countries with the highest COVID-19 recovery rates on 2020-05-10
SELECT
  country_name,
  ROUND(SAFE_DIVIDE(cumulative_recovered, cumulative_confirmed) * 100, 4) AS recovery_rate_percentage
FROM `bigquery-public-data.covid19_open_data.covid19_open_data`
WHERE
  date = '2020-05-10'
  AND aggregation_level = 0               -- country-level rows
  AND cumulative_confirmed > 50000        -- at least 50 000 confirmed cases
ORDER BY
  recovery_rate_percentage DESC
LIMIT 3;