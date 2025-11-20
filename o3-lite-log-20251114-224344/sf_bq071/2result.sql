WITH valid_hurricanes AS (
    SELECT
        "name",
        "latitude",
        "longitude"
    FROM "NOAA_DATA_PLUS"."NOAA_HURRICANES"."HURRICANES"
    WHERE "name" IS NOT NULL
      AND TRIM("name") <> ''
      AND UPPER(TRIM("name")) <> 'UNNAMED'
      AND "latitude" BETWEEN -90 AND 90
      AND "longitude" BETWEEN -180 AND 180
      AND "latitude" IS NOT NULL
      AND "longitude" IS NOT NULL
)
SELECT
    z."city",
    z."zip_code",
    z."state_code"                                       AS "state",
    COUNT(DISTINCT h."name")                            AS "hurricane_count",
    LISTAGG(DISTINCT h."name", ', ') 
        WITHIN GROUP (ORDER BY h."name")                AS "hurricanes"
FROM "NOAA_DATA_PLUS"."GEO_US_BOUNDARIES"."ZIP_CODES"   z
JOIN valid_hurricanes h
  ON ST_WITHIN(
        TO_GEOGRAPHY('POINT(' || h."longitude" || ' ' || h."latitude" || ')'),
        TO_GEOGRAPHY(z."zip_code_geom")
     )
GROUP BY
    z."city",
    z."zip_code",
    z."state_code"
ORDER BY
    "hurricane_count" DESC;