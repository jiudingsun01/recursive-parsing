WITH boundaries_tags AS (
    /* explode tags for multipolygon features */
    SELECT
        COALESCE("osm_id", "osm_way_id")            AS boundary_id,
        "geometry"                                  AS boundary_geom,
        tag.value:"key"::string                     AS tag_key,
        tag.value:"value"::string                   AS tag_val
    FROM GEO_OPENSTREETMAP.GEO_OPENSTREETMAP.PLANET_FEATURES
         , LATERAL FLATTEN(input => "all_tags") tag
    WHERE "feature_type" = 'multipolygons'
),
boundaries AS (
    /* keep only administrative boundaries */
    SELECT DISTINCT
        boundary_id,
        boundary_geom
    FROM boundaries_tags
    WHERE tag_key = 'boundary'
      AND tag_val = 'administrative'
),
nodes_tags AS (
    /* explode tags for point features (nodes) */
    SELECT
        "id"                                        AS node_id,
        "geometry"                                  AS node_geom,
        tag.value:"key"::string                     AS tag_key
    FROM GEO_OPENSTREETMAP.GEO_OPENSTREETMAP.PLANET_NODES
         , LATERAL FLATTEN(input => "all_tags") tag
    WHERE "geometry" IS NOT NULL
),
amenity_nodes AS (
    /* retain only nodes with an 'amenity' tag */
    SELECT DISTINCT
        node_id,
        node_geom
    FROM nodes_tags
    WHERE tag_key = 'amenity'
),
counts AS (
    /* count amenity POIs within each administrative boundary */
    SELECT
        b.boundary_id,
        COUNT(*) AS amenity_count
    FROM boundaries b
    JOIN amenity_nodes n
      ON ST_CONTAINS(
             TO_GEOGRAPHY(b.boundary_geom),
             TO_GEOGRAPHY(n.node_geom)
         )
    GROUP BY b.boundary_id
),
median_val AS (
    /* compute median of amenity counts */
    SELECT MEDIAN(amenity_count) AS med_cnt
    FROM counts
),
ranked AS (
    /* distance of each boundary’s count from the median */
    SELECT
        c.boundary_id,
        c.amenity_count,
        ABS(c.amenity_count - m.med_cnt) AS diff_to_median
    FROM counts c
    CROSS JOIN median_val m
)
SELECT boundary_id
FROM ranked
ORDER BY diff_to_median ASC, boundary_id
LIMIT 1;