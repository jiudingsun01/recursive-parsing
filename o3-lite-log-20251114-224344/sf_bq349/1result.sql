WITH admin_boundaries AS (   -- administrative multipolygon boundaries
    SELECT
        COALESCE("osm_id","osm_way_id")              AS boundary_id ,
        TO_GEOGRAPHY("geometry")                     AS geom
    FROM GEO_OPENSTREETMAP.GEO_OPENSTREETMAP.PLANET_FEATURES pf
         ,LATERAL FLATTEN(INPUT => PARSE_JSON(pf."all_tags")) tag
    WHERE pf."feature_type" = 'multipolygons'
      AND tag.value:"key"::string   = 'boundary'
      AND tag.value:"value"::string = 'administrative'
      AND pf."geometry" IS NOT NULL
), 
amenity_points AS (         -- points that have an amenity tag
    SELECT
        "osm_id"                                   AS poi_id ,
        TO_GEOGRAPHY("geometry")                   AS geom
    FROM GEO_OPENSTREETMAP.GEO_OPENSTREETMAP.PLANET_FEATURES_POINTS pp
         ,LATERAL FLATTEN(INPUT => PARSE_JSON(pp."all_tags")) tag
    WHERE tag.value:"key"::string = 'amenity'
      AND pp."geometry" IS NOT NULL
), 
boundary_counts AS (        -- count amenity POIs inside each boundary
    SELECT
        b.boundary_id ,
        COUNT(p.poi_id) AS amenity_count
    FROM admin_boundaries b
    LEFT JOIN amenity_points p
      ON ST_CONTAINS(b.geom , p.geom)
    GROUP BY b.boundary_id
), 
median_val AS (             -- median of amenity counts
    SELECT MEDIAN(amenity_count) AS median_cnt
    FROM boundary_counts
), 
ranked AS (                  -- boundary closest to the median
    SELECT
        bc.boundary_id ,
        ABS(bc.amenity_count - mv.median_cnt) AS diff_from_median ,
        ROW_NUMBER() OVER (ORDER BY ABS(bc.amenity_count - mv.median_cnt), bc.boundary_id) AS rn
    FROM boundary_counts bc
    CROSS JOIN median_val mv
)
SELECT boundary_id
FROM   ranked
WHERE  rn = 1;