WITH
-- List the required countries with the corresponding names used
-- in the COVID table and their ISO-3 codes used in World Bank tables
countries AS (
  SELECT * FROM UNNEST ([
    STRUCT('United States' AS country,
           'US'           AS covid_name,
           'USA'          AS iso3),
    ('France',           'France',         'FRA'),
    ('China',            'China',          'CHN'),
    ('Italy',            'Italy',          'ITA'),
    ('Spain',            'Spain',          'ESP'),
    ('Germany',          'Germany',        'DEU'),
    ('Iran',             'Iran',           'IRN')
  ])
),

-- Total confirmed COVID-19 cases on 2020-04-20 (sum over all provinces/regions)
covid_cases AS (
  SELECT
    c.country,
    SUM(s.confirmed) AS confirmed_cases
  FROM `bigquery-public-data.covid19_jhu_csse.summary` AS s
  JOIN countries AS c
    ON s.country_region = c.covid_name
  WHERE s.date = DATE '2020-04-20'
  GROUP BY c.country
),

-- 2020 total population from World Bank (indicator SP.POP.TOTL)
pop_2020 AS (
  SELECT
    c.country,
    id.value AS population_2020
  FROM `bigquery-public-data.world_bank_wdi.indicators_data` AS id
  JOIN countries AS c
    ON id.country_code = c.iso3
  WHERE id.indicator_code = 'SP.POP.TOTL'
    AND id.year = 2020
)

-- Final result: confirmed cases and cases per 100,000 population
SELECT
  cc.country,
  cc.confirmed_cases,
  p.population_2020,
  ROUND(cc.confirmed_cases / p.population_2020 * 100000, 4) AS cases_per_100k
FROM covid_cases AS cc
JOIN pop_2020 AS p
USING (country)
ORDER BY country;