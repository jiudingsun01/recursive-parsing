-- Top 10 countries (with a defined region) by the most recent value of
-- long-term external debt stocks (current US$)

WITH debt AS (
  SELECT
    country_name,
    country_code,
    year,
    value
  FROM
    `bigquery-public-data.world_bank_wdi.indicators_data`
  WHERE
    indicator_code = 'DT.DOD.DLXF.CD'   -- Long-term external debt stocks (current US$)
    AND value IS NOT NULL
),
latest_year AS (
  SELECT MAX(year) AS yr FROM debt
),
latest_debt AS (
  SELECT
    d.country_name,
    d.country_code,
    d.value
  FROM
    debt d
  JOIN
    latest_year ly
  ON
    d.year = ly.yr
)

SELECT
  ld.country_name,
  ld.value AS long_term_external_debt_usd
FROM
  latest_debt AS ld
JOIN
  `bigquery-public-data.world_bank_wdi.country_summary` AS cs
ON
  ld.country_code = cs.country_code
WHERE
  cs.region IS NOT NULL        -- Exclude aggregates/entries without a region
ORDER BY
  ld.value DESC
LIMIT 10;