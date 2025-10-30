SELECT
  c.geo_id AS county_fips_code,
  covid.county_name,
  covid.state,
  c.median_age,
  c.total_pop,
  covid.confirmed_cases,
  covid.deaths,
  ROUND(covid.confirmed_cases / c.total_pop * 100000, 2) AS cases_per_100k,
  ROUND(covid.deaths / c.total_pop * 100000, 2) AS deaths_per_100k,
  ROUND(
    CASE 
      WHEN covid.confirmed_cases > 0 THEN covid.deaths / covid.confirmed_cases * 100
      ELSE NULL
    END, 
    2
  ) AS case_fatality_rate_percentage
FROM `bigquery-public-data.census_bureau_acs.county_2020_5yr` c
JOIN `bigquery-public-data.covid19_usafacts.summary` covid
  ON c.geo_id = covid.county_fips_code
WHERE c.total_pop > 50000
  AND covid.date = DATE('2020-08-27')
  AND covid.confirmed_cases > 0
ORDER BY cases_per_100k DESC