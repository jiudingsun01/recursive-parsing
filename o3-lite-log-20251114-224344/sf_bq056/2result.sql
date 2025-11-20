/* -----------------------------------------------------------
   Count pairs of overlapping California roads (motorway,
   trunk, primary, secondary, residential) that do NOT share
   nodes and do NOT have a bridge tag.
------------------------------------------------------------*/
WITH

/* 1. California geometry (as GEOGRAPHY) */
ca_geom AS (
    SELECT ST_GEOGFROMWKB("state_geom") AS geom
    FROM   GEO_OPENSTREETMAP_BOUNDARIES.GEO_US_BOUNDARIES.STATES
    WHERE  "state_fips_code" = '06'                            -- California
),

/* 2. For every way that lies in CA, derive tag flags */
tags_per_way AS (
    SELECT
        pw."id"                                           AS way_id,
        pw."geometry"                                     AS geom_bin,
        pw."nodes"                                        AS nodes,
        MAX(CASE WHEN t.value:"key" = 'highway'
                  AND t.value:"value"::STRING IN
                         ('motorway','trunk','primary','secondary','residential')
                 THEN 1 ELSE 0 END)                       AS is_road,
        MAX(CASE WHEN t.value:"key" = 'bridge' THEN 1 ELSE 0 END) AS is_bridge
    FROM  GEO_OPENSTREETMAP_BOUNDARIES.GEO_OPENSTREETMAP.PLANET_WAYS pw,
          ca_geom cg,
          LATERAL FLATTEN(INPUT => pw."all_tags") t
    WHERE pw."geometry" IS NOT NULL
      AND ST_INTERSECTS(ST_GEOGFROMWKB(pw."geometry"), cg.geom)
    GROUP BY pw."id", pw."geometry", pw."nodes"
),

/* 3. Keep only desired road ways without bridge tag */
candidate_ways AS (
    SELECT
        way_id,
        ST_GEOGFROMWKB(geom_bin) AS g,
        nodes
    FROM   tags_per_way
    WHERE  is_road = 1
      AND  is_bridge = 0
),

/* 4. Explode nodes for each candidate way */
way_nodes AS (
    SELECT
        cw.way_id,
        fn.value:"id"::NUMBER AS node_id
    FROM   candidate_ways cw,
           LATERAL FLATTEN(INPUT => cw.nodes) fn
),

/* 5. All unordered pairs of candidate ways whose geometries intersect */
overlap_pairs AS (
    SELECT
        a.way_id AS way_id_1,
        b.way_id AS way_id_2
    FROM   candidate_ways a
    JOIN   candidate_ways b
      ON   a.way_id < b.way_id
    WHERE ST_INTERSECTS(a.g, b.g)
),

/* 6. Pairs that share at least one node (to be excluded) */
shared_node_pairs AS (
    SELECT DISTINCT
           wn1.way_id AS way_id_1,
           wn2.way_id AS way_id_2
    FROM   way_nodes wn1
    JOIN   way_nodes wn2
      ON   wn1.node_id = wn2.node_id
     AND   wn1.way_id  < wn2.way_id
)

/* 7. Final answer */
SELECT COUNT(*) AS overlapping_pair_count
FROM   overlap_pairs op
LEFT JOIN shared_node_pairs sp
       ON op.way_id_1 = sp.way_id_1
      AND op.way_id_2 = sp.way_id_2
WHERE  sp.way_id_1 IS NULL;