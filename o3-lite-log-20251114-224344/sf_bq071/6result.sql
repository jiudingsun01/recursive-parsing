WITH hurricanes AS (
    SELECT DISTINCT
           "name"                                                         AS hurricane_name,
           TO_GEOGRAPHY(
               'POINT(' || "longitude" || ' ' || "latitude" || ')'
           )                                                              AS geom
    FROM NOAA_DATA_PLUS.NOAA_HURRICANES."HURRICANES"
    WHERE "latitude"  BETWEEN -90  AND 90
      AND "longitude" BETWEEN -180 AND 180
      AND "name" IS NOT NULL
      AND TRIM("name") <> ''
      AND UPPER(TRIM("name")) <> 'UNNAMED'
),
zip_geos AS (
    SELECT
        "zip_code"                                   AS zip_code,
        "city"                                       AS city,
        "state_name"                                 AS state,
        TO_GEOGRAPHY("zip_code_geom")                AS geom
    FROM NOAA_DATA_PLUS.GEO_US_BOUNDARIES."ZIP_CODES"
)

SELECT
    z.city                                           AS "CITY",
    z.zip_code                                       AS "ZIP_CODE",
    z.state                                          AS "STATE",
    COUNT(DISTINCT h.hurricane_name)                 AS "COUNT_OF_HURRICANES",
    LISTAGG(DISTINCT h.hurricane_name, ', ') 
        WITHIN GROUP (ORDER BY h.hurricane_name)     AS "HURRICANES"
FROM zip_geos z
JOIN hurricanes h
  ON ST_WITHIN(h.geom, z.geom)
GROUP BY
    z.city,
    z.zip_code,
    z.state
ORDER BY
    "COUNT_OF_HURRICANES" DESC;