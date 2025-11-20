WITH gdp AS (
  SELECT
    c.region,
    i.value
  FROM `bigquery-public-data.world_bank_wdi.indicators_data` AS i
  JOIN `bigquery-public-data.world_bank_wdi.country_summary` AS c
    ON i.country_code = c.country_code
  WHERE
    i.indicator_code = 'NY.GDP.MKTP.KD'        -- GDP (constant 2015 US$)
    AND i.value IS NOT NULL
    AND c.region IS NOT NULL                   -- keep only actual regions
)

SELECT
  region,
  APPROX_QUANTILES(value, 2)[OFFSET(1)] AS median_gdp_constant_2015_usd
FROM gdp
GROUP BY region
ORDER BY median_gdp_constant_2015_usd DESC
LIMIT 1;