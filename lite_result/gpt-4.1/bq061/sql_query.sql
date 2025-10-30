SELECT 
  ca.geo_id AS tract_code
FROM 
  `bigquery-public-data.census_bureau_acs.censustract_2015_5yr` t2015
JOIN 
  `bigquery-public-data.census_bureau_acs.censustract_2018_5yr` t2018
    ON t2015.geo_id = t2018.geo_id
JOIN
  `bigquery-public-data.geo_census_tracts.census_tracts_california` ca
    ON t2015.geo_id = ca.geo_id
ORDER BY 
  (t2018.median_income - t2015.median_income) DESC
LIMIT 1