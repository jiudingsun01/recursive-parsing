/* ---------------------------------------------------------------
   1.  Get the GEOGRAPHY of Estonia (wikidata = Q191).
   2.  Collect every other multipolygon that
        • lies inside Estonia
        • has NO “wikidata” tag of its own.
      Keep its GEOGRAPHY, OSM id and (optional) name.
   3.  Count how many POINT-features fall inside
      each such multipolygon.
   4.  Return the two polygons with the largest counts.
-----------------------------------------------------------------*/
WITH estonia AS (                        -- Step 1
    SELECT
        TO_GEOGRAPHY("geometry") AS est_geom
    FROM GEO_OPENSTREETMAP.GEO_OPENSTREETMAP.PLANET_FEATURES pf
         , LATERAL FLATTEN(input => pf."all_tags") t
    WHERE pf."feature_type" = 'multipolygons'
      AND t.value:"key"   ::string = 'wikidata'
      AND t.value:"value" ::string = 'Q191'
    LIMIT 1
), candidates AS (                       -- Step 2
    SELECT
        TO_GEOGRAPHY(p."geometry")                               AS geom,
        p."osm_way_id"                                           AS poly_id,
        MAX(CASE WHEN f.value:"key" = 'name'
                 THEN f.value:"value" END)                       AS poly_name,
        MAX(CASE WHEN f.value:"key" = 'wikidata'
                 THEN f.value:"value" END)                       AS has_wikidata
    FROM GEO_OPENSTREETMAP.GEO_OPENSTREETMAP.PLANET_FEATURES p
         , LATERAL FLATTEN(input => p."all_tags") f
         , estonia e
    WHERE p."feature_type" = 'multipolygons'
      AND ST_CONTAINS(e.est_geom , TO_GEOGRAPHY(p."geometry"))   -- inside Estonia
    GROUP BY p."osm_way_id", p."geometry"
    HAVING has_wikidata IS NULL                                  -- exclude existing wikidata
), points_inside AS (                    -- Step 3
    SELECT
        c.poly_id,
        COALESCE(c.poly_name, '— no name —') AS poly_name,
        COUNT(*)                            AS pts_inside
    FROM candidates c
    JOIN GEO_OPENSTREETMAP.GEO_OPENSTREETMAP.PLANET_FEATURES_POINTS pt
      ON ST_CONTAINS(c.geom , TO_GEOGRAPHY(pt."geometry"))
    GROUP BY c.poly_id, c.poly_name
)
SELECT
    poly_name       AS "name",
    pts_inside      AS "points_inside"
FROM points_inside
ORDER BY pts_inside DESC
LIMIT 2;