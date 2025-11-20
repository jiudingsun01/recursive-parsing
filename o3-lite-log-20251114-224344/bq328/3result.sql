WITH gdp_2019 AS (
  SELECT
    cs.region,
    id.value
  FROM `bigquery-public-data.world_bank_wdi.indicators_data` AS id
  JOIN `bigquery-public-data.world_bank_wdi.country_summary` AS cs
    ON id.country_code = cs.country_code
  WHERE id.indicator_code = 'NY.GDP.MKTP.KD'   -- GDP (constant 2015 US$)
    AND id.year = 2019                         -- use a recent common year
    AND cs.region IS NOT NULL                  -- keep real regions
    AND id.value IS NOT NULL                   -- exclude missing values
)
SELECT
  region,
  median_gdp_constant_2015_usd
FROM (
  SELECT
    region,
    APPROX_QUANTILES(value, 2)[OFFSET(1)] AS median_gdp_constant_2015_usd -- 0.5 quantile
  FROM gdp_2019
  GROUP BY region
)
ORDER BY median_gdp_constant_2015_usd DESC
LIMIT 1;