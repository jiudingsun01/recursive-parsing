-- Top 10 countries with the largest long-term external debt (current US$)
-- using the World Development Indicators (smaller table than the debt dataset)

WITH debt AS (
  SELECT
    country_code,
    year,
    value
  FROM
    `bigquery-public-data.world_bank_wdi.indicators_data`
  WHERE
    indicator_code = 'DT.DOD.DLXF.CD'   -- External debt stocks, long-term (current US$)
    AND value IS NOT NULL
),
latest_debt AS (
  -- keep only the most recent observation per country
  SELECT
    country_code,
    FIRST_VALUE(value) OVER (
      PARTITION BY country_code
      ORDER BY year DESC
    ) AS latest_debt
  FROM debt
  QUALIFY
    ROW_NUMBER() OVER (PARTITION BY country_code ORDER BY year DESC) = 1
)

SELECT
  cs.short_name AS country,
  ld.latest_debt AS long_term_external_debt_usd
FROM
  latest_debt AS ld
JOIN
  `bigquery-public-data.world_bank_wdi.country_summary` AS cs
ON
  ld.country_code = cs.country_code
WHERE
  cs.region IS NOT NULL      -- exclude aggregates or entries without a specific region
ORDER BY
  long_term_external_debt_usd DESC
LIMIT 10;