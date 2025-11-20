/*  For every “The Home Depot” location, return the straight-line distance
    (in miles) to its single nearest “Lowe’s Home Improvement” location        */

WITH poi_coords AS (          -- 1. collect coordinates for both chains
    SELECT
        poi."POI_ID",
        UPPER(poi."POI_NAME")        AS poi_name_u,
        addr."LATITUDE"              AS lat,
        addr."LONGITUDE"             AS lon
    FROM US_REAL_ESTATE.CYBERSYN."POINT_OF_INTEREST_INDEX"                    AS poi
    JOIN US_REAL_ESTATE.CYBERSYN."POINT_OF_INTEREST_ADDRESSES_RELATIONSHIPS"  AS rel
          ON poi."POI_ID" = rel."POI_ID"
    JOIN US_REAL_ESTATE.CYBERSYN."US_ADDRESSES"                               AS addr
          ON rel."ADDRESS_ID" = addr."ADDRESS_ID"
    WHERE addr."LATITUDE"  IS NOT NULL
      AND addr."LONGITUDE" IS NOT NULL
      AND UPPER(poi."POI_NAME") IN ('THE HOME DEPOT',
                                    'LOWE''S',
                                    'LOWE''S HOME IMPROVEMENT')
),

home_depot AS (                -- 2. Home Depot POIs
    SELECT
        "POI_ID",
        lat,
        lon,
        ST_MAKEPOINT(lon, lat) AS geom
    FROM poi_coords
    WHERE poi_name_u = 'THE HOME DEPOT'
),

lowes AS (                     -- 3. Lowe’s POIs
    SELECT
        "POI_ID",
        lat,
        lon,
        ST_MAKEPOINT(lon, lat) AS geom
    FROM poi_coords
    WHERE poi_name_u IN ('LOWE''S', 'LOWE''S HOME IMPROVEMENT')
),

hd_lw_dist AS (                -- 4. pair each HD with nearby Lowe’s (° diff ≤ 1)
    SELECT
        hd."POI_ID" AS hd_poi_id,
        hd.lat      AS hd_lat,
        hd.lon      AS hd_lon,
        lw."POI_ID" AS lw_poi_id,
        lw.lat      AS lw_lat,
        lw.lon      AS lw_lon,
        ST_DISTANCE(hd.geom, lw.geom) AS dist_m
    FROM home_depot AS hd
    JOIN lowes      AS lw
      ON ABS(hd.lat - lw.lat) <= 1        -- coarse spatial filter
     AND ABS(hd.lon - lw.lon) <= 1
)

SELECT
    hd_poi_id                AS "HOME_DEPOT_POI_ID",
    hd_lat                   AS "HOME_DEPOT_LAT",
    hd_lon                   AS "HOME_DEPOT_LON",
    lw_poi_id                AS "LOWES_POI_ID",
    lw_lat                   AS "LOWES_LAT",
    lw_lon                   AS "LOWES_LON",
    ROUND(dist_m / 1609, 4)  AS "DISTANCE_MILES"
FROM hd_lw_dist
QUALIFY ROW_NUMBER() OVER (PARTITION BY hd_poi_id ORDER BY dist_m) = 1
ORDER BY "HOME_DEPOT_POI_ID";