WITH named_hurricanes AS (
    SELECT
        "sid",
        "name",
        -- Construct a GEOGRAPHY point only for valid coordinate pairs
        TO_GEOGRAPHY('POINT(' || "longitude" || ' ' || "latitude" || ')') AS "geom"
    FROM
        NOAA_DATA_PLUS.NOAA_HURRICANES."HURRICANES"
    WHERE
        "name" IS NOT NULL
        AND TRIM("name") <> ''
        AND "longitude" BETWEEN -180 AND 180     -- ensure valid longitude
        AND "latitude"  BETWEEN  -90 AND  90     -- ensure valid latitude
),

hurricanes_by_zip AS (
    SELECT
        z."city"       AS "CITY",
        z."zip_code"   AS "ZIP_CODE",
        z."state_code" AS "STATE",
        nh."sid",
        nh."name"
    FROM
        NOAA_DATA_PLUS.GEO_US_BOUNDARIES."ZIP_CODES" z
    JOIN
        named_hurricanes nh
      ON ST_WITHIN(
             nh."geom",
             TO_GEOGRAPHY(z."zip_code_geom")
         )
)

SELECT
    "CITY"                                           AS "city",
    "ZIP_CODE"                                       AS "zip_code",
    "STATE"                                          AS "state",
    COUNT(DISTINCT "sid")                            AS "hurricane_count",
    LISTAGG(DISTINCT "name", ', ') 
        WITHIN GROUP (ORDER BY "name")               AS "hurricanes"
FROM
    hurricanes_by_zip
GROUP BY
    "CITY",
    "ZIP_CODE",
    "STATE"
ORDER BY
    "hurricane_count" DESC;