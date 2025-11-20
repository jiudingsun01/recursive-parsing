WITH
-- 1.  All “The Home Depot” locations with coordinates
HOME_DEPOT AS (
    SELECT 
        poi."POI_ID",
        poi."POI_NAME",
        addr."LATITUDE",
        addr."LONGITUDE"
    FROM US_REAL_ESTATE.CYBERSYN.POINT_OF_INTEREST_INDEX                     AS poi
    JOIN US_REAL_ESTATE.CYBERSYN.POINT_OF_INTEREST_ADDRESSES_RELATIONSHIPS  AS rel
          ON poi."POI_ID" = rel."POI_ID"
    JOIN US_REAL_ESTATE.CYBERSYN.US_ADDRESSES                               AS addr
          ON rel."ADDRESS_ID" = addr."ADDRESS_ID"
    WHERE poi."POI_NAME" = 'The Home Depot'
),

-- 2.  All “Lowe’s Home Improvement” locations with coordinates
LOWES AS (
    SELECT 
        poi."POI_ID",
        poi."POI_NAME",
        addr."LATITUDE",
        addr."LONGITUDE"
    FROM US_REAL_ESTATE.CYBERSYN.POINT_OF_INTEREST_INDEX                     AS poi
    JOIN US_REAL_ESTATE.CYBERSYN.POINT_OF_INTEREST_ADDRESSES_RELATIONSHIPS  AS rel
          ON poi."POI_ID" = rel."POI_ID"
    JOIN US_REAL_ESTATE.CYBERSYN.US_ADDRESSES                               AS addr
          ON rel."ADDRESS_ID" = addr."ADDRESS_ID"
    WHERE poi."POI_NAME" = 'Lowe''s Home Improvement'
)

-- 3.  Pair every Home Depot with every Lowe’s, compute distance, and keep the closest Lowe’s
SELECT
    hd."POI_ID"   AS "HOME_DEPOT_POI_ID",
    hd."POI_NAME" AS "HOME_DEPOT_NAME",
    lw."POI_ID"   AS "NEAREST_LOWES_POI_ID",
    lw."POI_NAME" AS "LOWES_NAME",
    ROUND(
        ST_DISTANCE(
            ST_MAKEPOINT(hd."LONGITUDE", hd."LATITUDE"),   -- Home Depot point
            ST_MAKEPOINT(lw."LONGITUDE", lw."LATITUDE")    -- Lowe’s point
        ) / 1609,                                           -- convert meters → miles
        4
    ) AS "DISTANCE_MILES"
FROM HOME_DEPOT hd
CROSS JOIN LOWES  lw
QUALIFY ROW_NUMBER() OVER (
            PARTITION BY hd."POI_ID"
            ORDER BY ST_DISTANCE(
                        ST_MAKEPOINT(hd."LONGITUDE", hd."LATITUDE"),
                        ST_MAKEPOINT(lw."LONGITUDE", lw."LATITUDE")
                     )
        ) = 1          -- keep only the nearest Lowe’s for each Home Depot
ORDER BY "DISTANCE_MILES";