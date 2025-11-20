WITH admin_bounds AS (   -- administrative boundaries stored as multipolygons
    SELECT DISTINCT
           "osm_way_id"                               AS boundary_id,
           ST_GEOGFROMWKB("geometry")                 AS geom
    FROM GEO_OPENSTREETMAP.GEO_OPENSTREETMAP.PLANET_FEATURES,
         LATERAL FLATTEN(INPUT => "all_tags") tag
    WHERE "feature_type" = 'multipolygons'
      AND tag.value:key::string  = 'boundary'
      AND tag.value:value::string = 'administrative'
),
amenity_nodes AS (       -- points of interest that have an amenity tag
    SELECT DISTINCT
           "id"                                           AS node_id,
           ST_MAKEPOINT("longitude"::DOUBLE, "latitude"::DOUBLE) AS geom
    FROM GEO_OPENSTREETMAP.GEO_OPENSTREETMAP.PLANET_NODES,
         LATERAL FLATTEN(INPUT => "all_tags") tag
    WHERE "latitude" IS NOT NULL
      AND "longitude" IS NOT NULL
      AND tag.value:key::string = 'amenity'
),
boundary_amenity_counts AS (   -- number of amenity POIs in each boundary
    SELECT
        b.boundary_id,
        COALESCE(COUNT(n.node_id), 0) AS amenity_cnt
    FROM admin_bounds b
    LEFT JOIN amenity_nodes n
           ON ST_CONTAINS(b.geom, n.geom)
    GROUP BY b.boundary_id
),
median_val AS (          -- median of the counts
    SELECT
        PERCENTILE_CONT(0.5) WITHIN GROUP (ORDER BY amenity_cnt) AS median_cnt
    FROM boundary_amenity_counts
),
closest AS (             -- choose boundary whose count is closest to median
    SELECT
        bac.boundary_id,
        bac.amenity_cnt,
        ABS(bac.amenity_cnt - mv.median_cnt) AS diff_from_median,
        ROW_NUMBER() OVER (ORDER BY ABS(bac.amenity_cnt - mv.median_cnt), bac.boundary_id) AS rn
    FROM boundary_amenity_counts bac
    CROSS JOIN median_val mv
)
SELECT boundary_id AS "osm_way_id"
FROM   closest
WHERE  rn = 1;