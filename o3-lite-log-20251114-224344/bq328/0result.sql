-- Region with the highest median GDP (constant 2015 US$)
WITH gdp_by_region AS (
  SELECT
    cs.region,
    d.value
  FROM
    `bigquery-public-data.world_bank_wdi.indicators_data` AS d
  JOIN
    `bigquery-public-data.world_bank_wdi.country_summary` AS cs
  ON
    d.country_code = cs.country_code
  WHERE
    d.indicator_code = 'NY.GDP.MKTP.KD'   -- GDP (constant 2015 US$)
    AND d.value IS NOT NULL
    AND cs.region IS NOT NULL
)
SELECT
  region,
  -- Median (50th percentile) of GDP values per region
  APPROX_QUANTILES(value, 2)[OFFSET(1)] AS median_gdp_constant_2015_usd
FROM
  gdp_by_region
GROUP BY
  region
ORDER BY
  median_gdp_constant_2015_usd DESC
LIMIT 1;