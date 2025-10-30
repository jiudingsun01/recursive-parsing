SELECT
  country_name,
  SUM(value) AS total_population
FROM
  `bigquery-public-data.world_bank_wdi.indicators_data`
WHERE
  year = 2020
  AND country_name IN ('United States', 'France', 'China', 'Italy', 'Spain', 'Germany', 'Iran')
  AND (indicator_name = 'Population, total' OR indicator_code = 'SP.POP.TOTL')
GROUP BY
  country_name
ORDER BY
  country_name