WITH admin_boundaries AS (   -- administrative boundaries represented as multipolygons
    SELECT DISTINCT
           COALESCE("osm_id","osm_way_id")                                       AS boundary_id,
           TO_GEOGRAPHY("geometry")                                              AS geom,
           ST_XMIN(TO_GEOGRAPHY("geometry"))                                     AS min_lon,
           ST_XMAX(TO_GEOGRAPHY("geometry"))                                     AS max_lon,
           ST_YMIN(TO_GEOGRAPHY("geometry"))                                     AS min_lat,
           ST_YMAX(TO_GEOGRAPHY("geometry"))                                     AS max_lat
    FROM GEO_OPENSTREETMAP.GEO_OPENSTREETMAP.PLANET_FEATURES pf
         ,LATERAL FLATTEN(INPUT => pf."all_tags") tag
    WHERE pf."feature_type" = 'multipolygons'
      AND pf."geometry" IS NOT NULL
      AND tag.value:"key"::string  = 'boundary'
      AND tag.value:"value"::string = 'administrative'
),       
amenity_nodes AS (          -- all POIs with an amenity tag
    SELECT
           pn."id"                                                       AS node_id,
           COALESCE( TO_GEOGRAPHY(pn."geometry"),
                      ST_MAKEPOINT(pn."longitude"::FLOAT, pn."latitude"::FLOAT)
                    )                                                    AS geom,
           COALESCE(pn."longitude"::FLOAT , ST_X(TO_GEOGRAPHY(pn."geometry"))) AS lon,
           COALESCE(pn."latitude" ::FLOAT , ST_Y(TO_GEOGRAPHY(pn."geometry"))) AS lat
    FROM GEO_OPENSTREETMAP.GEO_OPENSTREETMAP.PLANET_NODES pn
         ,LATERAL FLATTEN(INPUT => pn."all_tags") tag
    WHERE tag.value:"key"::string = 'amenity'
      AND ( pn."geometry" IS NOT NULL 
            OR (pn."latitude" IS NOT NULL AND pn."longitude" IS NOT NULL) )
),   
boundary_poi_counts AS (    -- count amenity nodes contained in each boundary
    SELECT
        ab.boundary_id,
        COUNT(an.node_id)                                     AS poi_count
    FROM admin_boundaries ab
    JOIN amenity_nodes an
      ON an.lon BETWEEN ab.min_lon AND ab.max_lon
     AND an.lat BETWEEN ab.min_lat AND ab.max_lat
     AND ST_CONTAINS(ab.geom, an.geom)
    GROUP BY ab.boundary_id
),
median_val AS (             -- scalar median of POI counts
    SELECT MEDIAN(poi_count) AS median_poi
    FROM boundary_poi_counts
),
ranked AS (                 -- rank boundaries by closeness to median
    SELECT
        b.boundary_id,
        b.poi_count,
        m.median_poi,
        ABS(b.poi_count - m.median_poi)                    AS diff_from_median,
        ROW_NUMBER() OVER (ORDER BY ABS(b.poi_count - m.median_poi), b.boundary_id) AS rn
    FROM boundary_poi_counts b
    CROSS JOIN median_val m
)
SELECT boundary_id
FROM   ranked
WHERE  rn = 1;