-- Top 10 countries by the total (cumulative) long-term external debt (DOD, current US$)
WITH debt_totals AS (
  SELECT
    id.country_code,
    SUM(id.value) AS total_long_term_debt_usd
  FROM
    `bigquery-public-data.world_bank_wdi.indicators_data` AS id
  WHERE
    id.indicator_code = 'DT.DOD.DLXF.CD'   -- External debt stocks, long-term (DOD, current US$)
    AND id.value IS NOT NULL
  GROUP BY
    id.country_code
)

SELECT
  cs.short_name AS country,
  d.total_long_term_debt_usd
FROM
  debt_totals AS d
JOIN
  `bigquery-public-data.world_bank_wdi.country_summary` AS cs
ON
  d.country_code = cs.country_code
WHERE
  cs.region IS NOT NULL       -- exclude entities without a specified region
ORDER BY
  total_long_term_debt_usd DESC
LIMIT 10;