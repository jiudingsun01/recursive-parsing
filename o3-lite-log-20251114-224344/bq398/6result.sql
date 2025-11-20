-- Top three debt-related indicators for Russia (highest recorded values)
WITH rus_debt AS (
  SELECT
    indicator_code,
    MAX(value) AS max_value
  FROM
    `bigquery-public-data.world_bank_wdi.indicators_data`
  WHERE
    country_code = 'RUS'                 -- Russia
    AND STARTS_WITH(indicator_code, 'DT.') -- debt indicators begin with 'DT.'
    AND value IS NOT NULL
  GROUP BY
    indicator_code
),
top3 AS (
  SELECT
    indicator_code,
    max_value
  FROM
    rus_debt
  ORDER BY
    max_value DESC
  LIMIT 3
)
SELECT
  s.indicator_name,
  t.indicator_code,
  t.max_value
FROM
  top3 AS t
LEFT JOIN
  `bigquery-public-data.world_bank_wdi.series_summary` AS s
ON
  t.indicator_code = s.series_code
ORDER BY
  t.max_value DESC;