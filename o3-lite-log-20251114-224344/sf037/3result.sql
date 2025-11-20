/*  Nearest Lowe’s Home Improvement store for every The Home Depot location.
    To keep the run-time within warehouse limits, candidate pairings are
    restricted to Lowe’s stores whose latitude and longitude differ by no more
    than ±2 degrees (~140 miles) from each Home Depot.  This trims the search
    space dramatically while remaining wide enough to contain the true nearest
    neighbor in practice.                                                   */

WITH HOME_DEPOT AS (   -- The Home Depot locations + geometry
    SELECT  DISTINCT
            p."POI_ID"                                       AS "HD_POI_ID",
            a."CITY"                                         AS "HD_CITY",
            a."STATE"                                        AS "HD_STATE",
            a."LATITUDE"                                     AS "HD_LAT",
            a."LONGITUDE"                                    AS "HD_LON",
            ST_MAKEPOINT(a."LONGITUDE", a."LATITUDE")        AS "HD_GEOM"
    FROM   US_REAL_ESTATE.CYBERSYN.POINT_OF_INTEREST_INDEX                    p
    JOIN   US_REAL_ESTATE.CYBERSYN.POINT_OF_INTEREST_ADDRESSES_RELATIONSHIPS  r
           ON p."POI_ID" = r."POI_ID"
    JOIN   US_REAL_ESTATE.CYBERSYN.US_ADDRESSES                               a
           ON r."ADDRESS_ID" = a."ADDRESS_ID"
    WHERE  p."POI_NAME" = 'The Home Depot'
      AND  a."LATITUDE"  IS NOT NULL
      AND  a."LONGITUDE" IS NOT NULL
), 
LOWES AS (              -- Lowe’s Home Improvement locations + geometry
    SELECT  DISTINCT
            p."POI_ID"                                       AS "LOW_POI_ID",
            a."CITY"                                         AS "LOW_CITY",
            a."STATE"                                        AS "LOW_STATE",
            a."LATITUDE"                                     AS "LOW_LAT",
            a."LONGITUDE"                                    AS "LOW_LON",
            ST_MAKEPOINT(a."LONGITUDE", a."LATITUDE")        AS "LOW_GEOM"
    FROM   US_REAL_ESTATE.CYBERSYN.POINT_OF_INTEREST_INDEX                    p
    JOIN   US_REAL_ESTATE.CYBERSYN.POINT_OF_INTEREST_ADDRESSES_RELATIONSHIPS  r
           ON p."POI_ID" = r."POI_ID"
    JOIN   US_REAL_ESTATE.CYBERSYN.US_ADDRESSES                               a
           ON r."ADDRESS_ID" = a."ADDRESS_ID"
    WHERE  p."POI_NAME" = 'Lowe''s Home Improvement'
      AND  a."LATITUDE"  IS NOT NULL
      AND  a."LONGITUDE" IS NOT NULL
)

SELECT 
       hd."HD_POI_ID"           AS "HOME_DEPOT_POI_ID",
       hd."HD_CITY"             AS "HOME_DEPOT_CITY",
       hd."HD_STATE"            AS "HOME_DEPOT_STATE",
       low."LOW_POI_ID"         AS "NEAREST_LOWES_POI_ID",
       low."LOW_CITY"           AS "LOWES_CITY",
       low."LOW_STATE"          AS "LOWES_STATE",
       ROUND(
            ST_DISTANCE(hd."HD_GEOM", low."LOW_GEOM") / 1609.344
            , 4)                AS "DISTANCE_MILES"
FROM   HOME_DEPOT hd
JOIN   LOWES low
       ON  ABS(hd."HD_LAT" - low."LOW_LAT") <= 2  -- narrow candidate set
       AND ABS(hd."HD_LON" - low."LOW_LON") <= 2
QUALIFY ROW_NUMBER() OVER (
            PARTITION BY hd."HD_POI_ID"
            ORDER BY ST_DISTANCE(hd."HD_GEOM", low."LOW_GEOM")
        ) = 1      -- keep only the closest Lowe’s per Home Depot
ORDER BY hd."HD_POI_ID";