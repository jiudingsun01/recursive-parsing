WITH hurricanes_named AS (
    SELECT DISTINCT
           "sid",
           TRIM("name")                                                              AS hurricane_name,
           ST_MAKEPOINT(
               CASE 
                   WHEN "longitude" > 180  THEN "longitude" - 360
                   WHEN "longitude" < -180 THEN "longitude" + 360
                   ELSE "longitude"
               END ,
               "latitude"
           )                                                                         AS h_geo
    FROM NOAA_DATA_PLUS.NOAA_HURRICANES.HURRICANES
    WHERE TRIM("name") IS NOT NULL
      AND TRIM("name") <> ''
      AND UPPER(TRIM("name")) NOT LIKE 'UNNAMED%'            -- exclude unnamed storms
      AND "latitude" BETWEEN -90 AND 90                      -- ensure valid latitude
),
zip_hurricane AS (
    SELECT
        z."city",
        z."zip_code",
        z."state_name"                                                     AS state,
        hn.hurricane_name
    FROM NOAA_DATA_PLUS.GEO_US_BOUNDARIES.ZIP_CODES                   AS z
    JOIN hurricanes_named                                             AS hn
      ON ST_WITHIN(hn.h_geo, TO_GEOGRAPHY(z."zip_code_geom"))
),
agg AS (
    SELECT
        "city",
        "zip_code",
        state,
        COUNT(DISTINCT hurricane_name)                                     AS hurricane_count,
        LISTAGG(DISTINCT hurricane_name, ', ') 
            WITHIN GROUP (ORDER BY hurricane_name)                         AS hurricane_list
    FROM zip_hurricane
    GROUP BY "city", "zip_code", state
)
SELECT
    "city",
    "zip_code",
    state,
    hurricane_count,
    hurricane_list
FROM agg
ORDER BY hurricane_count DESC;