WITH covid AS (
  -- Confirmed cases on 2020-04-20
  SELECT
    country_region,
    SUM(confirmed) AS confirmed_cases
  FROM `bigquery-public-data.covid19_jhu_csse.summary`
  WHERE date = '2020-04-20'
    AND country_region IN ('US','France','China','Italy','Spain','Germany','Iran')
  GROUP BY country_region
),
pop AS (
  -- 2020 total population from World Bank (indicator SP.POP.TOTL)
  SELECT
    country_code,
    CAST(value AS INT64) AS population_2020
  FROM `bigquery-public-data.world_bank_wdi.indicators_data`
  WHERE indicator_code = 'SP.POP.TOTL'
    AND year = 2020
    AND country_code IN ('USA','FRA','CHN','ITA','ESP','DEU','IRN')
),
xwalk AS (
  -- Map country names in JHU data to World Bank ISO3 codes
  SELECT 'US'      AS country_region, 'USA' AS country_code UNION ALL
  SELECT 'France'  AS country_region, 'FRA' AS country_code UNION ALL
  SELECT 'China'   AS country_region, 'CHN' AS country_code UNION ALL
  SELECT 'Italy'   AS country_region, 'ITA' AS country_code UNION ALL
  SELECT 'Spain'   AS country_region, 'ESP' AS country_code UNION ALL
  SELECT 'Germany' AS country_region, 'DEU' AS country_code UNION ALL
  SELECT 'Iran'    AS country_region, 'IRN' AS country_code
)
SELECT
  c.country_region                    AS country,
  c.confirmed_cases,
  ROUND(c.confirmed_cases * 100000.0 / p.population_2020, 2) AS cases_per_100k
FROM covid c
JOIN xwalk w
  ON c.country_region = w.country_region
JOIN pop p
  ON w.country_code = p.country_code
ORDER BY country;