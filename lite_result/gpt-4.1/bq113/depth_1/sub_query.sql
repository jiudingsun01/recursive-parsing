SELECT
  area_fips,
  AVG(CASE WHEN year = '2000' THEN avg_construction_emplvl_month3 END) AS avg_empl_2000,
  AVG(CASE WHEN year = '2018' THEN avg_construction_emplvl_month3 END) AS avg_empl_2018
FROM `revursing-parsing.temp_recursive_parser.multitable_subquery_depth_0_20251030_012844_641d3b95`
WHERE
  area_fips LIKE '49%' -- Utah FIPS codes start with '49'
  AND year IN ('2000', '2018')
GROUP BY area_fips
ORDER BY area_fips