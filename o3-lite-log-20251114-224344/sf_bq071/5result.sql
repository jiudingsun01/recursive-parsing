WITH hurricanes_valid AS (
    SELECT
        "sid",
        "name",
        /*  Wrap longitudes that fall outside the valid -180..180 range
            (some storms cross the dateline and are stored with longitudes > 180) */
        CASE
            WHEN "longitude" > 180 THEN "longitude" - 360
            WHEN "longitude" < -180 THEN "longitude" + 360
            ELSE "longitude"
        END                               AS "adj_longitude",
        "latitude"
    FROM NOAA_DATA_PLUS.NOAA_HURRICANES."HURRICANES"
    WHERE "name" IS NOT NULL
      AND TRIM("name") <> ''          -- exclude unnamed storms
      AND "latitude" BETWEEN -90 AND 90
      AND "longitude" IS NOT NULL
      AND "latitude"  IS NOT NULL
)
SELECT
    z."city",
    z."zip_code",
    z."state_code"                                                         AS "state",
    COUNT(DISTINCT h."sid")                                                AS "count_of_hurricanes",
    LISTAGG(DISTINCT h."name", ', ') WITHIN GROUP (ORDER BY h."name")      AS "hurricane_names"
FROM NOAA_DATA_PLUS.GEO_US_BOUNDARIES."ZIP_CODES" AS z
JOIN hurricanes_valid AS h
  ON ST_WITHIN(
         ST_MAKEPOINT(h."adj_longitude", h."latitude"),        -- hurricane point
         TO_GEOGRAPHY(z."zip_code_geom")                       -- zip-code boundary
     )
GROUP BY
    z."city",
    z."zip_code",
    z."state_code"
ORDER BY
    "count_of_hurricanes" DESC;