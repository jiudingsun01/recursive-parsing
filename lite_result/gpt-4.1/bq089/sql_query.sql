SELECT
  county.facility_sub_region_2 AS county_name,
  county.facility_sub_region_2_code AS county_fips,
  COUNT(DISTINCT county.facility_place_id) AS vaccine_site_count,
  SUM(pop.total_pop) AS county_population,
  ROUND(COUNT(DISTINCT county.facility_place_id) / (SUM(pop.total_pop) / 1000), 3) AS vaccine_sites_per_1000_people
FROM `bigquery-public-data.covid19_vaccination_access.facility_boundary_us_all` county
JOIN `bigquery-public-data.census_bureau_acs.censustract_2018_5yr` pop
  ON county.facility_sub_region_2_code = SUBSTR(pop.geo_id, 3, 3)  -- match county FIPS, geo_id format: "06CCCCTTTTT"
WHERE county.facility_country_region = "United States"
  AND county.facility_sub_region_1 = "California"
GROUP BY county.facility_sub_region_2, county.facility_sub_region_2_code
ORDER BY vaccine_sites_per_1000_people DESC