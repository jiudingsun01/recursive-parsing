WITH latest_country_gdp AS (
  -- For every country pick its most recent GDP (constant 2015 US$) value
  SELECT
    country_code,
    value AS gdp_value
  FROM (
    SELECT
      country_code,
      value,
      ROW_NUMBER() OVER (PARTITION BY country_code ORDER BY year DESC) AS rn
    FROM `bigquery-public-data.world_bank_wdi.indicators_data`
    WHERE indicator_code = 'NY.GDP.MKTP.KD'        -- GDP (constant 2015 US$)
      AND value IS NOT NULL
  )
  WHERE rn = 1                                     -- keep only the latest year per country
),
gdp_with_region AS (
  -- attach World Bank regions, keep only actual countries (region not null)
  SELECT
    cs.region,
    lg.gdp_value
  FROM latest_country_gdp AS lg
  JOIN `bigquery-public-data.world_bank_wdi.country_summary` AS cs
    ON lg.country_code = cs.country_code
  WHERE cs.region IS NOT NULL
)
SELECT
  region,
  APPROX_QUANTILES(gdp_value, 2)[OFFSET(1)] AS median_gdp_constant_2015_usd
FROM gdp_with_region
GROUP BY region
ORDER BY median_gdp_constant_2015_usd DESC
LIMIT 1;