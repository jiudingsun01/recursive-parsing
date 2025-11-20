/*  Count countries where BOTH of these conditions held between 2017-2018:
    1. Total population (indicator SP.POP.TOTL) increased by >1%
    2. Current health expenditure per capita, PPP (indicator SH.XPD.CHEX.PP.CD) increased by >1%
*/

WITH pop_growth AS (
  SELECT
    country_code,
    SAFE_DIVIDE(
      MAX(IF(year = 2018, value, NULL)) -
      MAX(IF(year = 2017, value, NULL)),
      MAX(IF(year = 2017, value, NULL))
    ) AS pop_growth_ratio
  FROM `bigquery-public-data.world_bank_wdi.indicators_data`
  WHERE indicator_code = 'SP.POP.TOTL'   -- Total population
    AND year IN (2017, 2018)
  GROUP BY country_code
  HAVING
    MAX(IF(year = 2018, value, NULL)) IS NOT NULL
    AND MAX(IF(year = 2017, value, NULL)) IS NOT NULL
),
chexp_growth AS (
  SELECT
    country_code,
    SAFE_DIVIDE(
      MAX(IF(year = 2018, value, NULL)) -
      MAX(IF(year = 2017, value, NULL)),
      MAX(IF(year = 2017, value, NULL))
    ) AS chexp_growth_ratio
  FROM `bigquery-public-data.world_bank_wdi.indicators_data`
  WHERE indicator_code = 'SH.XPD.CHEX.PP.CD'   -- Current health expenditure per capita (PPP, current intl $)
    AND year IN (2017, 2018)
  GROUP BY country_code
  HAVING
    MAX(IF(year = 2018, value, NULL)) IS NOT NULL
    AND MAX(IF(year = 2017, value, NULL)) IS NOT NULL
)

SELECT
  COUNT(*) AS countries_with_growth_over_1_percent
FROM pop_growth AS p
JOIN chexp_growth AS h
USING (country_code)
WHERE p.pop_growth_ratio  > 0.01
  AND h.chexp_growth_ratio > 0.01;