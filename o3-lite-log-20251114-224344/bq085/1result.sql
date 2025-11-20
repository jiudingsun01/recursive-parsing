WITH mapping AS (
  SELECT 'US'     AS country_region, 'USA' AS country_code, 'United States' AS country_name UNION ALL
  SELECT 'France' AS country_region, 'FRA' AS country_code, 'France'        AS country_name UNION ALL
  SELECT 'China'  AS country_region, 'CHN' AS country_code, 'China'         AS country_name UNION ALL
  SELECT 'Italy'  AS country_region, 'ITA' AS country_code, 'Italy'         AS country_name UNION ALL
  SELECT 'Spain'  AS country_region, 'ESP' AS country_code, 'Spain'         AS country_name UNION ALL
  SELECT 'Germany'AS country_region, 'DEU' AS country_code, 'Germany'       AS country_name UNION ALL
  SELECT 'Iran'   AS country_region, 'IRN' AS country_code, 'Iran'          AS country_name
),

/* total confirmed cases on 2020-04-20 */
cases AS (
  SELECT
    country_region,
    SUM(confirmed) AS confirmed_cases
  FROM `bigquery-public-data.covid19_jhu_csse.summary`
  WHERE date = '2020-04-20'
    AND country_region IN (SELECT country_region FROM mapping)
  GROUP BY country_region
),

/* 2020 population from World Bank data */
population AS (
  SELECT
    country_code,
    SUM(value) AS population_2020
  FROM `bigquery-public-data.world_bank_wdi.indicators_data`
  WHERE indicator_code = 'SP.POP.TOTL'
    AND year = 2020
    AND country_code IN (SELECT country_code FROM mapping)
  GROUP BY country_code
)

SELECT
  m.country_name,
  c.confirmed_cases,
  ROUND(c.confirmed_cases / p.population_2020 * 100000, 4) AS cases_per_100k_population
FROM mapping     AS m
JOIN cases       AS c ON m.country_region = c.country_region
JOIN population  AS p ON m.country_code   = p.country_code
ORDER BY m.country_name;