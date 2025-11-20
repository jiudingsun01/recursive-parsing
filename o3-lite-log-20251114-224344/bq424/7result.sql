-- Top 10 countries by total (all-years) long-term external debt, excluding entries without a region
WITH long_term_debt AS (
  SELECT
    country_code,
    SUM(value) AS total_long_term_debt_usd
  FROM
    `bigquery-public-data.world_bank_wdi.indicators_data`
  WHERE
    indicator_code = 'DT.DOD.DLXF.CD'   -- Long-term external debt stocks (current US$)
    AND value IS NOT NULL
  GROUP BY
    country_code
)
SELECT
  cs.short_name AS country,
  ltd.total_long_term_debt_usd
FROM
  long_term_debt                     AS ltd
JOIN
  `bigquery-public-data.world_bank_wdi.country_summary` AS cs
ON
  ltd.country_code = cs.country_code
WHERE
  cs.region IS NOT NULL              -- exclude aggregates / unspecified regions
ORDER BY
  ltd.total_long_term_debt_usd DESC
LIMIT 10;