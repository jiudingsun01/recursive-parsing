WITH zip_polygons AS (
    SELECT
        "zip_code",
        "city",
        "state_name"                              AS "state",
        TO_GEOGRAPHY("zip_code_geom")             AS "geom"
    FROM NOAA_DATA_PLUS.GEO_US_BOUNDARIES.ZIP_CODES
    WHERE "zip_code_geom" IS NOT NULL
),
hurricane_points AS (
    SELECT
        "sid",
        TRIM("name")                              AS "name",
        -- Re-map longitudes > 180 to the -180..180 range
        CASE
            WHEN "longitude" > 180  THEN "longitude" - 360
            WHEN "longitude" < -180 THEN "longitude" + 360
            ELSE "longitude"
        END                                       AS "adj_lon",
        "latitude"
    FROM NOAA_DATA_PLUS.NOAA_HURRICANES.HURRICANES
    WHERE "name" IS NOT NULL
      AND TRIM("name") <> ''
      AND UPPER(TRIM("name")) <> 'UNNAMED'
      AND "latitude" BETWEEN -90 AND 90
      AND "longitude" BETWEEN -360 AND 360
)
SELECT
    z."city",
    z."zip_code",
    z."state",
    COUNT(DISTINCT h."sid")                                                            AS "hurricane_count",
    LISTAGG(DISTINCT h."name", ', ') WITHIN GROUP (ORDER BY h."name")                  AS "hurricanes"
FROM zip_polygons z
JOIN hurricane_points h
  ON ST_WITHIN(
         ST_MAKEPOINT(h."adj_lon", h."latitude"),
         z."geom"
     )
GROUP BY
    z."city",
    z."zip_code",
    z."state"
HAVING COUNT(DISTINCT h."sid") > 0
ORDER BY
    "hurricane_count" DESC;