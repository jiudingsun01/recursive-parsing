/*  Return the number of bus stops belonging to the single bus-network
    that has the most stops inside the Denmark (wikidata = Q35) boundary     */

WITH denmark AS (          ---------------------------------------------------
    /* Denmark national boundary – take a single multipolygon geometry      */
    SELECT
        ST_GEOGFROMWKB(r."geometry") AS geom
    FROM GEO_OPENSTREETMAP.GEO_OPENSTREETMAP."PLANET_RELATIONS"      r,
         LATERAL FLATTEN(INPUT => r."all_tags")                      tag
    WHERE tag.value:"key"::string  = 'wikidata'
      AND tag.value:"value"::string = 'Q35'
      AND r."geometry" IS NOT NULL
      AND r."visible" = TRUE
    LIMIT 1
),

bus_points AS (        -------------------------------------------------------
    /* All point features that are bus stops, have a network tag, and are   */
    /* roughly in the geographic bbox of Denmark (to speed up the query)    */
    SELECT
        ST_GEOGFROMWKB(pf."geometry")                    AS geog,
        MAX(CASE WHEN t.value:"key"::string = 'network'
                 THEN t.value:"value"::string END)       AS network
    FROM GEO_OPENSTREETMAP.GEO_OPENSTREETMAP."PLANET_FEATURES_POINTS" pf,
         LATERAL FLATTEN(INPUT => pf."all_tags") t
    WHERE pf."geometry" IS NOT NULL
    GROUP BY pf."geometry"
    HAVING
        MAX(CASE WHEN t.value:"key"::string = 'highway'
                 THEN t.value:"value"::string END) = 'bus_stop'
        AND MAX(CASE WHEN t.value:"key"::string = 'network'
                     THEN t.value:"value"::string END) IS NOT NULL
        -- simple latitude / longitude window around Denmark
        AND ST_Y( ST_GEOGFROMWKB(pf."geometry") ) BETWEEN 54 AND 58
        AND ST_X( ST_GEOGFROMWKB(pf."geometry") ) BETWEEN 7  AND 16
),

stops_in_denmark AS ( --------------------------------------------------------
    /* Keep only bus stops that are truly within Denmark’s polygon          */
    SELECT
        bp.network
    FROM bus_points bp
    CROSS JOIN denmark d
    WHERE ST_CONTAINS(d.geom, bp.geog)
)

SELECT  ------------------------------------------------------ final result --
       COUNT(*)  AS "NUM_BUS_STOPS"
FROM (
      SELECT network, COUNT(*) AS cnt
      FROM stops_in_denmark
      GROUP BY network
      ORDER BY cnt DESC
      LIMIT 1
     );