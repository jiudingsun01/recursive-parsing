/*---------------------------------------------------------------
  Count of distinct unordered pairs of roads in California that
    • are tagged highway = motorway | trunk | primary | secondary | residential
    • have NO bridge tag
    • geometrically intersect (overlap)
    • do NOT share any node
----------------------------------------------------------------*/
WITH
/* 1.  California outline as GEOGRAPHY */
"CA" AS (
    SELECT TO_GEOGRAPHY("state_geom") AS "geom"
    FROM GEO_OPENSTREETMAP_BOUNDARIES.GEO_US_BOUNDARIES.STATES
    WHERE "state" = 'CA'
),

/* 2.  Raw candidate ways that intersect California */
"ROADS_RAW" AS (
    SELECT
        w."id"                                            AS "road_id",
        TO_GEOGRAPHY(w."geometry")                        AS "geom",
        PARSE_JSON(COALESCE(w."nodes", '[]'))             AS "nodes",
        PARSE_JSON(COALESCE(w."all_tags", '[]'))          AS "tags"
    FROM GEO_OPENSTREETMAP_BOUNDARIES.GEO_OPENSTREETMAP.PLANET_WAYS w,
         "CA"
    WHERE w."geometry" IS NOT NULL
      AND ST_INTERSECTS(TO_GEOGRAPHY(w."geometry"), "CA"."geom")
),

/* 3.  Extract highway value and bridge flag for each road */
"TAGS" AS (
    SELECT
        rr."road_id",
        /* any highway value that matches required classes */
        MAX(CASE
                WHEN t.value:"key"::STRING = 'highway'
                     AND t.value:"value"::STRING IN
                         ('motorway','trunk','primary','secondary','residential')
                THEN t.value:"value"::STRING
            END)                               AS "highway_val",
        /* flag if any bridge tag exists */
        MAX(CASE
                WHEN t.value:"key"::STRING = 'bridge' THEN 1
                ELSE 0
            END)                               AS "has_bridge"
    FROM "ROADS_RAW" rr,
         LATERAL FLATTEN(input => rr."tags") t
    GROUP BY rr."road_id"
),

/* 4.  Keep only roads with desired highway class and no bridge tag */
"FILTERED_ROADS" AS (
    SELECT
        rr."road_id",
        rr."geom",
        rr."nodes"
    FROM "ROADS_RAW" rr
    JOIN "TAGS" tg
      ON rr."road_id" = tg."road_id"
    WHERE tg."highway_val" IS NOT NULL     -- desired highway class exists
      AND tg."has_bridge" = 0              -- no bridge tag
),

/* 5.  Expand nodes for each remaining road */
"ROAD_NODES" AS (
    SELECT
        fr."road_id",
        fn.value:"id"::STRING AS "node_id"
    FROM "FILTERED_ROADS" fr,
         LATERAL FLATTEN(input => fr."nodes") fn
),

/* 6.  Pairs of roads that share at least one node (to exclude) */
"SHARED_NODE_PAIRS" AS (
    SELECT DISTINCT
        LEAST(rn1."road_id", rn2."road_id")   AS "road_id_1",
        GREATEST(rn1."road_id", rn2."road_id") AS "road_id_2"
    FROM "ROAD_NODES" rn1
    JOIN "ROAD_NODES" rn2
      ON rn1."node_id" = rn2."node_id"
     AND rn1."road_id" < rn2."road_id"
),

/* 7.  Pairs whose geometries intersect */
"GEOM_OVERLAP_PAIRS" AS (
    SELECT
        r1."road_id" AS "road_id_1",
        r2."road_id" AS "road_id_2"
    FROM "FILTERED_ROADS" r1
    JOIN "FILTERED_ROADS" r2
      ON r1."road_id" < r2."road_id"
    WHERE ST_INTERSECTS(r1."geom", r2."geom")
),

/* 8.  Overlapping pairs that do NOT share nodes */
"VALID_PAIRS" AS (
    SELECT gp."road_id_1", gp."road_id_2"
    FROM "GEOM_OVERLAP_PAIRS" gp
    LEFT JOIN "SHARED_NODE_PAIRS" sp
           ON gp."road_id_1" = sp."road_id_1"
          AND gp."road_id_2" = sp."road_id_2"
    WHERE sp."road_id_1" IS NULL
)

/* 9.  Result */
SELECT COUNT(*) AS "NUM_OVERLAPPING_ROAD_PAIRS"
FROM "VALID_PAIRS";