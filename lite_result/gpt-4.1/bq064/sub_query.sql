WITH tract_zip_overlaps AS (
  SELECT
    t.geo_id AS tract_geo_id,
    t.tract_geom,
    t.area_land_meters AS tract_area_land_meters,
    z.zip_code,
    z.zip_code_geom,
    z.internal_point_geom AS zip_internal_point_geom,
    ST_INTERSECTION(t.tract_geom, z.zip_code_geom) AS overlap_geom,
    ST_AREA(ST_INTERSECTION(t.tract_geom, z.zip_code_geom)) AS overlap_area
  FROM `bigquery-public-data.geo_census_tracts.us_census_tracts_national` t
  JOIN `bigquery-public-data.geo_us_boundaries.zip_codes` z
    ON ST_INTERSECTS(t.tract_geom, z.zip_code_geom)
),
allocated AS (
  SELECT
    o.zip_code,
    o.tract_geo_id,
    o.zip_internal_point_geom,
    o.overlap_area,
    o.tract_area_land_meters,
    a.total_pop,
    a.median_income,
    -- Ensure safe division for zero area tracts
    CASE 
      WHEN o.tract_area_land_meters > 0 THEN o.overlap_area / o.tract_area_land_meters
      ELSE 0
    END AS overlap_pct
  FROM tract_zip_overlaps o
  JOIN `bigquery-public-data.census_bureau_acs.censustract_2017_5yr` a
    ON o.tract_geo_id = a.geo_id
)
SELECT
  zip_code,
  SUM(overlap_pct * total_pop) AS allocated_population,
  SUM(overlap_pct * median_income) AS allocated_income,
  ANY_VALUE(zip_internal_point_geom) AS zip_internal_representative_point
FROM allocated
GROUP BY zip_code
HAVING allocated_population > 0
ORDER BY zip_code