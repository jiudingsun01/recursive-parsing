WITH denmark AS (   -- Denmark multipolygon (wikidata = Q35)
    SELECT 
        TO_GEOGRAPHY(f."geometry") AS geom
    FROM GEO_OPENSTREETMAP.GEO_OPENSTREETMAP.PLANET_FEATURES f,
         LATERAL FLATTEN(input => f."all_tags") t
    WHERE t.value:"key" = 'wikidata' 
      AND t.value:"value" = 'Q35'
    LIMIT 1                                -- take one Denmark geometry
),
relation_tags AS (   -- extract relevant tags per relation
    SELECT
        r."id" AS relation_id,
        MAX(IFF(t.value:"key" = 'route'   AND t.value:"value" = 'bus', 1, 0))  AS is_bus_route,
        MAX(IFF(t.value:"key" = 'network', t.value:"value"::STRING, NULL))      AS network
    FROM GEO_OPENSTREETMAP.GEO_OPENSTREETMAP.PLANET_RELATIONS r,
         LATERAL FLATTEN(input => r."all_tags") t
    GROUP BY r."id"
),
bus_relations AS (   -- keep only bus relations that have a network tag
    SELECT relation_id, network
    FROM relation_tags
    WHERE is_bus_route = 1
      AND network IS NOT NULL
),
bus_route_stops AS ( -- node members (stop/platform) of those relations
    SELECT 
        br.network,
        m.value:"id"::NUMBER AS node_id
    FROM bus_relations br
    JOIN GEO_OPENSTREETMAP.GEO_OPENSTREETMAP.PLANET_RELATIONS r
          ON r."id" = br.relation_id
    , LATERAL FLATTEN(input => r."members") m
    WHERE m.value:"type" = 'n'
      AND m.value:"role" IN ('stop','platform')
),
stop_points AS (     -- attach coordinates to the node IDs
    SELECT 
        b.network,
        b.node_id,
        ST_MAKEPOINT(n."longitude"::DOUBLE, n."latitude"::DOUBLE) AS geog
    FROM bus_route_stops b
    JOIN GEO_OPENSTREETMAP.GEO_OPENSTREETMAP.PLANET_NODES n
          ON n."id" = b.node_id
    WHERE n."longitude" IS NOT NULL 
      AND n."latitude"  IS NOT NULL
),
stops_in_denmark AS ( -- retain only stops within Denmark boundary
    SELECT DISTINCT 
        s.network,
        s.node_id
    FROM stop_points s
    CROSS JOIN denmark d
    WHERE ST_CONTAINS(d.geom, s.geog)
),
network_counts AS (   -- count stops per network
    SELECT 
        network,
        COUNT(node_id) AS stop_count
    FROM stops_in_denmark
    GROUP BY network
)
-- final result: number of stops in the largest bus network inside Denmark
SELECT 
    MAX(stop_count) AS number_of_bus_stops
FROM network_counts;