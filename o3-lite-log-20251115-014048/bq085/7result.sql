-- COVID-19 confirmed cases (2020-04-20) and cases per 100,000 population (2020)
WITH countries AS (
  -- Mapping between JHU country names and World Bank ISO3 codes / names
  SELECT 'US'      AS covid_country, 'USA' AS country_code, 'United States'        AS wb_country_name UNION ALL
  SELECT 'France'  AS covid_country, 'FRA' AS country_code, 'France'               AS wb_country_name UNION ALL
  SELECT 'China'   AS covid_country, 'CHN' AS country_code, 'China'                AS wb_country_name UNION ALL
  SELECT 'Italy'   AS covid_country, 'ITA' AS country_code, 'Italy'                AS wb_country_name UNION ALL
  SELECT 'Spain'   AS covid_country, 'ESP' AS country_code, 'Spain'                AS wb_country_name UNION ALL
  SELECT 'Germany' AS covid_country, 'DEU' AS country_code, 'Germany'              AS wb_country_name UNION ALL
  SELECT 'Iran'    AS covid_country, 'IRN' AS country_code, 'Iran, Islamic Rep.'   AS wb_country_name
),
-- Total confirmed cases per country on 2020-04-20
covid_cases AS (
  SELECT
    c.country_code,
    SUM(s.confirmed) AS confirmed_cases
  FROM `bigquery-public-data.covid19_jhu_csse.summary` AS s
  JOIN countries AS c
    ON s.country_region = c.covid_country
  WHERE s.date = '2020-04-20'
  GROUP BY c.country_code
),
-- 2020 total population per country
pop_2020 AS (
  SELECT
    country_code,
    SUM(value) AS population_2020
  FROM `bigquery-public-data.world_bank_wdi.indicators_data`
  WHERE indicator_code = 'SP.POP.TOTL'
    AND year = 2020
    AND country_code IN ('USA','FRA','CHN','ITA','ESP','DEU','IRN')
  GROUP BY country_code
)
-- Final result combining cases and population
SELECT
  c.wb_country_name            AS country,
  covid_cases.confirmed_cases  AS confirmed_cases_2020_04_20,
  pop_2020.population_2020,
  ROUND(covid_cases.confirmed_cases / pop_2020.population_2020 * 100000, 4) AS cases_per_100k_population
FROM countries AS c
JOIN covid_cases USING (country_code)
JOIN pop_2020 USING (country_code)
ORDER BY country;