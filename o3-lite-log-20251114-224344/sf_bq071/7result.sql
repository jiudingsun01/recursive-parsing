SELECT
    z."city",
    z."zip_code",
    z."state_code"                                            AS "state",
    COUNT(DISTINCT h."sid")                                   AS "count_hurricanes",
    LISTAGG(DISTINCT h."name", ', ') 
        WITHIN GROUP (ORDER BY h."name")                      AS "hurricanes"
FROM NOAA_DATA_PLUS.GEO_US_BOUNDARIES."ZIP_CODES"  z
JOIN NOAA_DATA_PLUS.NOAA_HURRICANES."HURRICANES"   h
  ON  h."latitude"  IS NOT NULL
  AND h."longitude" IS NOT NULL
  AND h."name" IS NOT NULL
  AND TRIM(h."name") <> ''
  AND UPPER(TRIM(h."name")) NOT LIKE 'UNNAMED%'
  AND ST_WITHIN(
        ST_POINT(
            CASE 
                WHEN h."longitude" > 180 THEN h."longitude" - 360 
                ELSE h."longitude" 
            END,
            h."latitude"
        ),
        TO_GEOGRAPHY(z."zip_code_geom")
      )
GROUP BY 
    z."city",
    z."zip_code",
    z."state_code"
ORDER BY 
    "count_hurricanes" DESC;