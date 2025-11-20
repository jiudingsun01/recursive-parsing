-- Region with the highest median GDP (constant 2015 US$)
WITH gdp AS (
  SELECT
    cs.region,
    id.value
  FROM `bigquery-public-data.world_bank_wdi.indicators_data` AS id
  JOIN `bigquery-public-data.world_bank_wdi.country_summary` AS cs
    ON id.country_code = cs.country_code
  WHERE id.indicator_code = 'NY.GDP.MKTP.KD'         -- GDP (constant 2015 US$)
    AND cs.region IS NOT NULL                       -- keep only country entries with a region
    AND id.value IS NOT NULL                        -- exclude missing GDP values
)
SELECT
  region,
  APPROX_QUANTILES(value, 2)[OFFSET(1)] AS median_gdp_constant_2015_usd
FROM gdp
GROUP BY region
ORDER BY median_gdp_constant_2015_usd DESC
LIMIT 1;