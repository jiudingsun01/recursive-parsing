WITH denmark AS (
    /* Geometry of Denmark (Wikidata Q35) */
    SELECT
        ST_GEOGFROMWKB("geometry") AS geog
    FROM GEO_OPENSTREETMAP.GEO_OPENSTREETMAP.PLANET_FEATURES PF,
         LATERAL FLATTEN(INPUT => PF."all_tags") TAG
    WHERE TAG.value:"key"::string  = 'wikidata'
      AND TAG.value:"value"::string = 'Q35'
      AND PF."feature_type" = 'multipolygons'
    LIMIT 1
),
relation_basic AS (
    /* Extract relevant tags for every relation */
    SELECT
        PR."id"                                                       AS rel_id,
        ST_GEOGFROMWKB(PR."geometry")                                 AS rel_geog,
        MAX(CASE WHEN AT.value:"key"::string = 'route'    THEN AT.value:"value"::string END)    AS route_tag,
        MAX(CASE WHEN AT.value:"key"::string = 'type'     THEN AT.value:"value"::string END)    AS type_tag,
        MAX(CASE WHEN AT.value:"key"::string = 'network'  THEN AT.value:"value"::string END)    AS network,
        PR."members"                                                  AS members
    FROM GEO_OPENSTREETMAP.GEO_OPENSTREETMAP.PLANET_RELATIONS PR,
         LATERAL FLATTEN(INPUT => PR."all_tags") AT
    GROUP BY PR."id", PR."geometry", PR."members"
),
bus_relations_dk AS (
    /* Keep only bus route relations inside Denmark and having a network tag */
    SELECT
        rb.rel_id,
        rb.network,
        rb.members
    FROM relation_basic rb
    JOIN denmark d
      ON ST_INTERSECTS(d.geog, rb.rel_geog)
    WHERE rb.route_tag = 'bus'
      AND rb.type_tag  = 'route'
      AND rb.network IS NOT NULL
),
network_stop_members AS (
    /* Count stop/platform members for each relation and aggregate by network */
    SELECT
        br.network,
        COUNT(*) AS stop_cnt
    FROM bus_relations_dk br,
         LATERAL FLATTEN(INPUT => br.members) m
    WHERE m.value:"role"::string IN ('stop','platform')
    GROUP BY br.network
),
network_totals AS (
    /* Sum stops over all relations per network */
    SELECT
        network,
        SUM(stop_cnt) AS total_stops
    FROM network_stop_members
    GROUP BY network
)
SELECT 
    MAX(total_stops) AS max_bus_stops_in_denmark
FROM network_totals;