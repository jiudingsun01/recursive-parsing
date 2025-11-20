WITH zip_geoms AS (
    SELECT
        "city",
        "zip_code",
        "state_code"                             AS "state",
        TO_GEOGRAPHY("zip_code_geom")            AS geom
    FROM
        NOAA_DATA_PLUS.GEO_US_BOUNDARIES.ZIP_CODES
    WHERE
        "zip_code_geom" IS NOT NULL
),    
hurricane_pts AS (
    SELECT DISTINCT
        "name",
        ST_POINT("longitude", "latitude")        AS pt
    FROM
        NOAA_DATA_PLUS.NOAA_HURRICANES.HURRICANES
    WHERE
        "name" IS NOT NULL
        AND TRIM("name") <> ''                       -- exclude unnamed storms
        AND "longitude" BETWEEN -180 AND 180         -- filter invalid longitudes
        AND "latitude"  BETWEEN  -90 AND  90         -- filter invalid latitudes
)
SELECT
    z."city",
    z."zip_code",
    z."state",
    COUNT(DISTINCT h."name")                                                    AS "count_of_hurricanes",
    LISTAGG(DISTINCT h."name", ', ') WITHIN GROUP (ORDER BY h."name")           AS "hurricanes"
FROM
    zip_geoms z
JOIN
    hurricane_pts h
    ON ST_WITHIN(h.pt, z.geom)
GROUP BY
    z."city",
    z."zip_code",
    z."state"
HAVING
    COUNT(DISTINCT h."name") > 0
ORDER BY
    "count_of_hurricanes" DESC;