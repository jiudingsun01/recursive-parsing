/*  Returns the greatest number of bus stops that belong to a single bus
    network and whose positions fall inside Denmark’s multipolygon
    (identified by wikidata = 'Q35').                                        */

WITH denmark AS (   /* Denmark’s administrative boundary geometry */
    SELECT
        TO_GEOGRAPHY("geometry") AS geom
    FROM "GEO_OPENSTREETMAP"."GEO_OPENSTREETMAP"."PLANET_FEATURES" pf,
         LATERAL FLATTEN (INPUT => pf."all_tags") tag
    WHERE tag.value:"key"::STRING = 'wikidata'
      AND tag.value:"value"::STRING = 'Q35'
    LIMIT 1
),

/* Points that lie inside Denmark’s geometry and are potential bus stops
   (identified by tags).                                                    */
candidate_points AS (
    SELECT
        pfp."osm_id"           AS osm_id,
        TO_GEOGRAPHY(pfp."geometry") AS geom,
        pfp."all_tags"         AS all_tags
    FROM "GEO_OPENSTREETMAP"."GEO_OPENSTREETMAP"."PLANET_FEATURES_POINTS" pfp,
         denmark dk
    WHERE pfp."geometry" IS NOT NULL
      AND ST_INTERSECTS(TO_GEOGRAPHY(pfp."geometry"), dk.geom)
),

/* Flatten tags and extract only those that are relevant                    */
flat_tags AS (
    SELECT
        cp.osm_id,
        tag.value:"key"::STRING   AS tag_key,
        tag.value:"value"::STRING AS tag_val
    FROM candidate_points cp,
         LATERAL FLATTEN(INPUT => cp.all_tags) tag
    WHERE tag.value:"key"::STRING IN ('highway','public_transport','network')
),

/* Determine if point is a bus stop and capture its network                 */
stop_info AS (
    SELECT
        osm_id,
        MAX(CASE WHEN tag_key = 'network' THEN tag_val END) AS network,
        MAX(
            CASE
                WHEN tag_key = 'highway'          AND tag_val = 'bus_stop' THEN 1
                WHEN tag_key = 'public_transport' AND tag_val IN ('platform','stop_position','station','stop') THEN 1
                ELSE 0
            END
        ) AS is_bus_stop
    FROM flat_tags
    GROUP BY osm_id
),

/* Final list of bus stops with a defined network inside Denmark            */
bus_stops AS (
    SELECT
        si.network
    FROM stop_info        si
    WHERE si.is_bus_stop = 1
      AND si.network IS NOT NULL
)

/* Count stops per network and return the maximum count                     */
SELECT MAX(stop_count) AS most_bus_stops
FROM (
    SELECT
        network,
        COUNT(*) AS stop_count
    FROM bus_stops
    GROUP BY network
);