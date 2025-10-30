SELECT
  za.state_name,
  SUM(pz.population) AS population_2010
FROM `bigquery-public-data.census_bureau_usa.population_by_zip_2010` pz
JOIN `bigquery-public-data.utility_us.zipcode_area` za
  ON pz.zipcode = za.zipcode
WHERE pz.minimum_age IS NULL
  AND pz.maximum_age IS NULL
  AND pz.gender IS NULL
GROUP BY za.state_name
ORDER BY population_2010 DESC