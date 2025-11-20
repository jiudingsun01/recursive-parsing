/*  Count the number of distinct pairs of California OSM ways that
    1) are tagged highway = motorway|trunk|primary|secondary|residential
    2) have no bridge=* tag
    3) have geometries that intersect
    4) do not share any common node                                            */

WITH ca_boundary AS (   ----------------------------------------------------------------
    /* Geometry of California */
    SELECT TO_GEOGRAPHY("state_geom") AS geom
    FROM GEO_OPENSTREETMAP_BOUNDARIES.GEO_US_BOUNDARIES.STATES
    WHERE "state" = 'CA'
),

base_ways AS (          ----------------------------------------------------------------
    /* Planet ways whose geometries intersect California and are visible */
    SELECT
        w."id"                            AS way_id,
        TO_GEOGRAPHY(w."geometry")        AS geom,
        w."all_tags"                      AS all_tags,
        w."nodes"                         AS nodes_raw
    FROM GEO_OPENSTREETMAP_BOUNDARIES.GEO_OPENSTREETMAP.PLANET_WAYS w,
         ca_boundary cb
    WHERE w."visible" = TRUE
      AND w."geometry" IS NOT NULL
      AND ST_INTERSECTS(TO_GEOGRAPHY(w."geometry"), cb.geom)
),

way_tags AS (            ----------------------------------------------------------------
    /* Flatten tags into (way_id, key, value) rows */
    SELECT
        bw.way_id,
        LOWER(f.value:"key"::STRING)   AS tag_key,
        LOWER(f.value:"value"::STRING) AS tag_val
    FROM base_ways bw,
         TABLE(FLATTEN(input => PARSE_JSON(bw.all_tags))) f
),

tag_summary AS (         ----------------------------------------------------------------
    /* For each way derive flags: has_good_highway , has_bridge */
    SELECT
        way_id,
        MAX(CASE WHEN tag_key = 'highway'
                      AND tag_val IN ('motorway','trunk','primary','secondary','residential')
                 THEN 1 ELSE 0 END)      AS has_good_highway,
        MAX(CASE WHEN tag_key = 'bridge' THEN 1 ELSE 0 END) AS has_bridge
    FROM way_tags
    GROUP BY way_id
),

filtered_ways AS (       ----------------------------------------------------------------
    /* Apply tag-based filters */
    SELECT
        bw.way_id,
        bw.geom,
        PARSE_JSON(bw.nodes_raw) AS nodes_json
    FROM base_ways bw
    JOIN tag_summary ts
      ON bw.way_id = ts.way_id
    WHERE ts.has_good_highway = 1
      AND ts.has_bridge       = 0
),

way_nodes AS (           ----------------------------------------------------------------
    /* Expand each way into its node ids */
    SELECT
        fw.way_id,
        fn.value:"id"::NUMBER AS node_id
    FROM filtered_ways fw,
         TABLE(FLATTEN(input => fw.nodes_json)) fn
),

overlapping_geoms AS (   ----------------------------------------------------------------
    /* Candidate pairs whose geometries overlap */
    SELECT
        w1.way_id AS way_id1,
        w2.way_id AS way_id2
    FROM filtered_ways w1
    JOIN filtered_ways w2
      ON w1.way_id < w2.way_id
     AND ST_INTERSECTS(w1.geom, w2.geom)
),

shared_node_pairs AS (   ----------------------------------------------------------------
    /* Pairs that share at least one common node */
    SELECT DISTINCT
        LEAST(n1.way_id, n2.way_id) AS way_id1,
        GREATEST(n1.way_id, n2.way_id) AS way_id2
    FROM way_nodes n1
    JOIN way_nodes n2
      ON n1.node_id = n2.node_id
     AND n1.way_id < n2.way_id
)

SELECT COUNT(*) AS overlapping_nonconnected_pairs
FROM overlapping_geoms og
LEFT JOIN shared_node_pairs sn
  ON og.way_id1 = sn.way_id1
 AND og.way_id2 = sn.way_id2
WHERE sn.way_id1 IS NULL;