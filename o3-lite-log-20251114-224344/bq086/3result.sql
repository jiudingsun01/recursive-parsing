/*--------------------------------------------------------------------
  Share of population confirmed with COVID-19 by 2020-06-30
  – Uses small, filtered subsets to minimise bytes scanned
--------------------------------------------------------------------*/

-- 1. Get 2018 total-population for each country from WDI
WITH pop_2018 AS (
  SELECT
    country_code,
    ANY_VALUE(country_name) AS country_name,   -- get a name for display
    MAX(value)            AS population_2018   -- population total in 2018
  FROM `bigquery-public-data.world_bank_wdi.indicators_data`
  WHERE indicator_code = 'SP.POP.TOTL'          -- total population indicator
    AND year = 2018
    AND value IS NOT NULL
  GROUP BY country_code
),

-- 2. Get cumulative confirmed COVID-19 cases as of 2020-06-30 (country level)
covid_jun30 AS (
  SELECT
    iso_3166_1_alpha_3           AS country_code,
    SUM(cumulative_confirmed)    AS cumulative_confirmed
  FROM `bigquery-public-data.covid19_open_data.covid19_open_data`
  WHERE
    date = '2020-06-30'           -- partition filter
    AND aggregation_level = 0     -- national totals only
  GROUP BY country_code
)

-- 3. Combine and compute percentage
SELECT
  p.country_code,
  p.country_name,
  c.cumulative_confirmed,
  p.population_2018,
  ROUND(100 * c.cumulative_confirmed / p.population_2018, 4) AS percent_population_confirmed
FROM pop_2018 AS p
JOIN covid_jun30 AS c
  ON p.country_code = c.country_code
WHERE p.population_2018 > 0
ORDER BY percent_population_confirmed DESC;