WITH home_depot AS (   -- all The Home Depot locations with coordinates
    SELECT
        poi."POI_ID",
        poi."POI_NAME",
        addr."LATITUDE",
        addr."LONGITUDE"
    FROM US_REAL_ESTATE.CYBERSYN.POINT_OF_INTEREST_INDEX                   poi
    JOIN US_REAL_ESTATE.CYBERSYN.POINT_OF_INTEREST_ADDRESSES_RELATIONSHIPS rel
      ON poi."POI_ID" = rel."POI_ID"
    JOIN US_REAL_ESTATE.CYBERSYN.US_ADDRESSES                              addr
      ON rel."ADDRESS_ID" = addr."ADDRESS_ID"
    WHERE poi."POI_NAME" = 'The Home Depot'
      AND addr."LATITUDE"  IS NOT NULL
      AND addr."LONGITUDE" IS NOT NULL
),
lowes AS (           -- all Lowe's Home Improvement locations with coordinates
    SELECT
        poi."POI_ID",
        poi."POI_NAME",
        addr."LATITUDE",
        addr."LONGITUDE"
    FROM US_REAL_ESTATE.CYBERSYN.POINT_OF_INTEREST_INDEX                   poi
    JOIN US_REAL_ESTATE.CYBERSYN.POINT_OF_INTEREST_ADDRESSES_RELATIONSHIPS rel
      ON poi."POI_ID" = rel."POI_ID"
    JOIN US_REAL_ESTATE.CYBERSYN.US_ADDRESSES                              addr
      ON rel."ADDRESS_ID" = addr."ADDRESS_ID"
    WHERE poi."POI_NAME" = 'Lowe''s Home Improvement'
      AND addr."LATITUDE"  IS NOT NULL
      AND addr."LONGITUDE" IS NOT NULL
)

SELECT
    hd."POI_ID"        AS "HOME_DEPOT_POI_ID",
    lw."POI_ID"        AS "LOWES_POI_ID",
    ST_DISTANCE(                               -- distance in meters
        ST_MAKEPOINT(hd."LONGITUDE", hd."LATITUDE"),
        ST_MAKEPOINT(lw."LONGITUDE", lw."LATITUDE")
    ) / 1609          AS "DISTANCE_MILES"      -- convert meters → miles
FROM home_depot hd
CROSS JOIN lowes  lw
QUALIFY ROW_NUMBER() OVER (
            PARTITION BY hd."POI_ID"
            ORDER BY ST_DISTANCE(
                       ST_MAKEPOINT(hd."LONGITUDE", hd."LATITUDE"),
                       ST_MAKEPOINT(lw."LONGITUDE", lw."LATITUDE")
                     )
        ) = 1          -- keep only the nearest Lowe's for each Home Depot
ORDER BY "DISTANCE_MILES";