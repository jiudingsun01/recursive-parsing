-- Region with the highest median GDP (constant 2015 US$)
WITH gdp_per_country AS (
  SELECT
    cs.region,
    id.value AS gdp_value
  FROM
    `bigquery-public-data.world_bank_wdi.indicators_data` AS id
  JOIN
    `bigquery-public-data.world_bank_wdi.country_summary` AS cs
  ON
    id.country_code = cs.country_code
  WHERE
    id.indicator_code = 'NY.GDP.MKTP.KD'          -- GDP (constant 2015 US$)
    AND id.value IS NOT NULL                      -- exclude missing values
    AND cs.region IS NOT NULL                     -- keep only actual regions (exclude aggregate “regions” that have NULL)
), region_medians AS (
  SELECT
    region,
    APPROX_QUANTILES(gdp_value, 2)[OFFSET(1)] AS median_gdp
  FROM
    gdp_per_country
  GROUP BY
    region
)
SELECT
  region,
  median_gdp
FROM
  region_medians
ORDER BY
  median_gdp DESC
LIMIT 1;