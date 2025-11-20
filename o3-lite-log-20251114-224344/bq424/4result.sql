WITH debt AS (
  SELECT
    id.country_name,
    id.country_code,
    cs.region,
    id.year,
    id.value
  FROM `bigquery-public-data.world_bank_wdi.indicators_data` AS id
  JOIN `bigquery-public-data.world_bank_wdi.country_summary` AS cs
    ON id.country_code = cs.country_code
  WHERE id.indicator_code = 'DT.DOD.DLXF.CD'      -- Long-term external debt, total (current US$)
    AND id.year >= 2015                           -- reduce scanned data; keeps recent years
    AND id.value IS NOT NULL
    AND cs.region IS NOT NULL                     -- exclude aggregates / unspecified region
),
latest_per_country AS (
  SELECT
    country_name,
    region,
    year,
    value,
    ROW_NUMBER() OVER (PARTITION BY country_code ORDER BY year DESC) AS rn
  FROM debt
)
SELECT
  country_name,
  region,
  year,
  value AS long_term_external_debt_usd
FROM latest_per_country
WHERE rn = 1               -- most recent year per country
ORDER BY value DESC
LIMIT 10;