/*  Return, for every “The Home Depot” store in the POI data,
    the straight-line (great-circle) distance in miles to its
    closest “Lowe’s Home Improvement” location.                  */

WITH

/* ---------------- 1)  All Home Depot locations with coordinates ---------------- */
"HOME_DEPOT" AS (
    SELECT DISTINCT
        p."POI_ID",
        p."POI_NAME",
        r."ADDRESS_ID",
        a."LATITUDE",
        a."LONGITUDE"
    FROM US_REAL_ESTATE.CYBERSYN."POINT_OF_INTEREST_INDEX"                    p
    JOIN US_REAL_ESTATE.CYBERSYN."POINT_OF_INTEREST_ADDRESSES_RELATIONSHIPS"  r
          ON p."POI_ID" = r."POI_ID"
    JOIN US_REAL_ESTATE.CYBERSYN."US_ADDRESSES"                               a
          ON r."ADDRESS_ID" = a."ADDRESS_ID"
    WHERE LOWER(p."POI_NAME") LIKE '%home depot%'
      AND a."LATITUDE"  IS NOT NULL
      AND a."LONGITUDE" IS NOT NULL
),

/* ---------------- 2)  All Lowe’s locations with coordinates -------------------- */
"LOWES" AS (
    SELECT DISTINCT
        p."POI_ID",
        p."POI_NAME",
        r."ADDRESS_ID",
        a."LATITUDE",
        a."LONGITUDE"
    FROM US_REAL_ESTATE.CYBERSYN."POINT_OF_INTEREST_INDEX"                    p
    JOIN US_REAL_ESTATE.CYBERSYN."POINT_OF_INTEREST_ADDRESSES_RELATIONSHIPS"  r
          ON p."POI_ID" = r."POI_ID"
    JOIN US_REAL_ESTATE.CYBERSYN."US_ADDRESSES"                               a
          ON r."ADDRESS_ID" = a."ADDRESS_ID"
    WHERE LOWER(p."POI_NAME") LIKE '%lowe''s home improvement%'
      AND a."LATITUDE"  IS NOT NULL
      AND a."LONGITUDE" IS NOT NULL
),

/* ---------------- 3)  Pair each Home Depot with Lowe’s within ~1° box ----------- */
"PAIRWISE" AS (
    SELECT
        hd."POI_ID"      AS "HOME_DEPOT_POI_ID",
        hd."POI_NAME"    AS "HOME_DEPOT_NAME",
        hd."ADDRESS_ID"  AS "HOME_DEPOT_ADDRESS_ID",
        hd."LATITUDE"    AS "HOME_DEPOT_LATITUDE",
        hd."LONGITUDE"   AS "HOME_DEPOT_LONGITUDE",

        lw."POI_ID"      AS "LOWES_POI_ID",
        lw."POI_NAME"    AS "LOWES_NAME",
        lw."ADDRESS_ID"  AS "LOWES_ADDRESS_ID",
        lw."LATITUDE"    AS "LOWES_LATITUDE",
        lw."LONGITUDE"   AS "LOWES_LONGITUDE",

        ST_DISTANCE(
            ST_MAKEPOINT(hd."LONGITUDE", hd."LATITUDE"),
            ST_MAKEPOINT(lw."LONGITUDE", lw."LATITUDE")
        ) / 1609                       AS "DISTANCE_MILES"   -- meters ➜ miles
    FROM "HOME_DEPOT" hd
    JOIN "LOWES"     lw
      ON ABS(hd."LATITUDE"  - lw."LATITUDE")  <= 1   -- coarse spatial filter
     AND ABS(hd."LONGITUDE" - lw."LONGITUDE") <= 1
)

/* ---------------- 4)  Pick the nearest Lowe’s for each Home Depot -------------- */
SELECT
    "HOME_DEPOT_POI_ID",
    "HOME_DEPOT_NAME",
    "HOME_DEPOT_ADDRESS_ID",
    "HOME_DEPOT_LATITUDE",
    "HOME_DEPOT_LONGITUDE",
    "LOWES_POI_ID",
    "LOWES_NAME",
    "LOWES_ADDRESS_ID",
    "LOWES_LATITUDE",
    "LOWES_LONGITUDE",
    ROUND("DISTANCE_MILES", 4) AS "DISTANCE_MILES"
FROM (
    SELECT
        p.*,
        ROW_NUMBER() OVER (
            PARTITION BY "HOME_DEPOT_POI_ID"
            ORDER BY "DISTANCE_MILES"
        ) AS "RN"
    FROM "PAIRWISE" p
)
WHERE "RN" = 1
ORDER BY "DISTANCE_MILES";