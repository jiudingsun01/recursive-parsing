SELECT 
  acs.geo_id AS county_fips,
  acs.geo_id AS county_identifier,
  acs.households AS total_households,
  snap.total_snap_participating_households AS total_snap_households,
  (acs.income_less_10000 + acs.income_10000_14999 + acs.income_15000_19999) AS under_20k_households,
  SAFE_DIVIDE(acs.income_less_10000 + acs.income_10000_14999 + acs.income_15000_19999, snap.total_snap_participating_households) AS under_20k_to_snap_ratio
FROM `revursing-parsing.temp_recursive_parser.multitable_subquery_depth_0_20251030_014406_78a1cc81` snap
JOIN `bigquery-public-data.census_bureau_acs.county_2017_5yr` acs
  ON snap.county_fips = acs.geo_id
ORDER BY snap.total_snap_participating_households DESC
LIMIT 10