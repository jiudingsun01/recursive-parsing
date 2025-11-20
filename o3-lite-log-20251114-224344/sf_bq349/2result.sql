WITH boundaries AS (
    /* 1. All administrative boundaries stored as multipolygons            */
    SELECT DISTINCT
           pf."osm_way_id"    AS boundary_id,
           TO_GEOGRAPHY(pf."geometry") AS geom
    FROM GEO_OPENSTREETMAP.GEO_OPENSTREETMAP.PLANET_FEATURES pf,
         LATERAL FLATTEN(input => pf."all_tags") tag
    WHERE pf."feature_type" = 'multipolygons'
      AND tag.value:"key"::STRING   = 'boundary'
      AND tag.value:"value"::STRING = 'administrative'
      AND pf."osm_way_id" IS NOT NULL
      AND pf."geometry"  IS NOT NULL
), 

amenity_nodes AS (
    /* 2. Points of interest (POIs) that carry an 'amenity' tag            */
    SELECT DISTINCT
           pn."id"         AS node_id,
           ST_MAKEPOINT(pn."longitude"::FLOAT, pn."latitude"::FLOAT) AS geog
    FROM GEO_OPENSTREETMAP.GEO_OPENSTREETMAP.PLANET_NODES pn,
         LATERAL FLATTEN(input => pn."all_tags") tag
    WHERE pn."visible" = TRUE
      AND pn."latitude"  IS NOT NULL
      AND pn."longitude" IS NOT NULL
      AND tag.value:"key"::STRING = 'amenity'
), 

boundary_counts AS (
    /* 3. Count amenity-tagged POIs inside each boundary                   */
    SELECT
        b.boundary_id,
        COUNT(n.node_id) AS amenity_cnt
    FROM boundaries b
    LEFT JOIN amenity_nodes n
           ON ST_CONTAINS(b.geom, n.geog)
    GROUP BY b.boundary_id
), 

median_val AS (
    /* 4. Compute median of the counts                                     */
    SELECT MEDIAN(amenity_cnt) AS med_cnt
    FROM boundary_counts
), 

ranked_boundaries AS (
    /* 5. Rank boundaries by closeness of their count to the median        */
    SELECT
        bc.boundary_id,
        bc.amenity_cnt,
        m.med_cnt,
        ABS(bc.amenity_cnt - m.med_cnt) AS diff,
        ROW_NUMBER() OVER (ORDER BY ABS(bc.amenity_cnt - m.med_cnt), bc.boundary_id) AS rn
    FROM boundary_counts bc
    CROSS JOIN median_val m
)

SELECT boundary_id
FROM ranked_boundaries
WHERE rn = 1;