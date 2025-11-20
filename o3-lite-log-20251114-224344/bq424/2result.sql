WITH latest_long_term_debt AS (
  SELECT
    d.country_name,
    d.country_code,
    d.year,
    d.value AS long_term_external_debt_usd,
    ROW_NUMBER() OVER (PARTITION BY d.country_code ORDER BY d.year DESC) AS rn
  FROM
    `bigquery-public-data.world_bank_wdi.indicators_data` AS d
  JOIN
    `bigquery-public-data.world_bank_wdi.country_summary` AS cs
  ON
    d.country_code = cs.country_code
  WHERE
    d.indicator_code = 'DT.DOD.DLXF.CD'      -- Long-term external debt (current US$)
    AND d.value IS NOT NULL                  -- keep only actual data
    AND cs.region IS NOT NULL                -- exclude aggregates / unspecified regions
    AND cs.region <> ''                      -- exclude empty region strings
)

SELECT
  country_name,
  country_code,
  year,
  long_term_external_debt_usd
FROM
  latest_long_term_debt
WHERE
  rn = 1                        -- most recent year per country
ORDER BY
  long_term_external_debt_usd DESC
LIMIT 10;