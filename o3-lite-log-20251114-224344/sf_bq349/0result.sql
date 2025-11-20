WITH admin_boundaries AS (   -- all administrative boundaries stored as multipolygons
    SELECT
        COALESCE("osm_id", "osm_way_id")              AS "boundary_id",
        "geometry"
    FROM GEO_OPENSTREETMAP.GEO_OPENSTREETMAP.PLANET_FEATURES,
         LATERAL FLATTEN(input => "all_tags") tag
    WHERE "feature_type" = 'multipolygons'
      AND tag.value:"key"::string   = 'boundary'
      AND tag.value:"value"::string = 'administrative'
      AND "geometry" IS NOT NULL
), 
amenity_nodes AS (           -- all POIs that carry an 'amenity' tag
    SELECT
        "id",
        "geometry"
    FROM GEO_OPENSTREETMAP.GEO_OPENSTREETMAP.PLANET_NODES,
         LATERAL FLATTEN(input => "all_tags") tag
    WHERE tag.value:"key"::string = 'amenity'
      AND "geometry" IS NOT NULL
), 
boundary_poi_counts AS (     -- count of amenity–POIs per boundary
    SELECT
        ab."boundary_id",
        COUNT(an."id") AS "poi_count"
    FROM admin_boundaries ab
    LEFT JOIN amenity_nodes an
      ON ST_CONTAINS(
            TO_GEOGRAPHY(ab."geometry"),
            TO_GEOGRAPHY(an."geometry")
         )
    GROUP BY ab."boundary_id"
), 
stats AS (                    -- attach overall median and distance to it
    SELECT
        "boundary_id",
        "poi_count",
        MEDIAN("poi_count") OVER ()                           AS "median_count",
        ABS("poi_count" - MEDIAN("poi_count") OVER ())        AS "diff_to_median"
    FROM boundary_poi_counts
)
SELECT 
    "boundary_id" AS "osm_id_closest_to_median"
FROM stats
ORDER BY 
    "diff_to_median" ASC,     -- closest to the median
    "boundary_id" ASC         -- tie-breaker
LIMIT 1;