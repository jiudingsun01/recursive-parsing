WITH boundaries AS (   -- administrative boundaries stored as multipolygons
    SELECT DISTINCT 
           "osm_way_id"                                     AS boundary_id ,
           ST_GEOGFROMWKB("geometry")                       AS geom
    FROM GEO_OPENSTREETMAP.GEO_OPENSTREETMAP.PLANET_FEATURES
         ,LATERAL FLATTEN (INPUT => "all_tags") tag
    WHERE "feature_type" = 'multipolygons'
      AND tag.value:"key"::string   = 'boundary'
      AND tag.value:"value"::string = 'administrative'
      AND "geometry" IS NOT NULL
), 
amenity_points AS (     -- points of interest that have an amenity tag
    SELECT 
           ST_GEOGFROMWKB("geometry") AS geom
    FROM GEO_OPENSTREETMAP.GEO_OPENSTREETMAP.PLANET_FEATURES_POINTS
         ,LATERAL FLATTEN (INPUT => "all_tags") tag
    WHERE tag.value:"key"::string = 'amenity'
      AND "geometry" IS NOT NULL
), 
boundary_counts AS (    -- count amenity POIs per boundary
    SELECT 
        b.boundary_id,
        COUNT(p.geom)   AS amenity_count
    FROM boundaries b
    LEFT JOIN amenity_points p
           ON ST_CONTAINS(b.geom, p.geom)
    GROUP BY b.boundary_id
), 
median_table AS (       -- overall median of amenity counts
    SELECT MEDIAN(amenity_count) AS median_cnt
    FROM boundary_counts
)
SELECT 
    boundary_id        -- OpenStreetMap ID whose amenity count is closest to the median
FROM (
      SELECT 
          bc.boundary_id,
          bc.amenity_count,
          ABS(bc.amenity_count - mt.median_cnt) AS diff_to_median
      FROM boundary_counts bc
      CROSS JOIN median_table mt
)
ORDER BY diff_to_median ASC, boundary_id
LIMIT 1;