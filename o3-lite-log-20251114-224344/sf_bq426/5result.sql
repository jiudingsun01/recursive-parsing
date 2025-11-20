WITH zip_10019_geom AS (   -- geometry for ZIP code 10019
    SELECT TO_GEOGRAPHY("zip_code_geom") AS geom
    FROM "NEW_YORK_CITIBIKE_1"."GEO_US_BOUNDARIES"."ZIP_CODES"
    WHERE "zip_code" = '10019'
),
central_park AS (         -- identify the Central Park weather-station codes
    SELECT DISTINCT "usaf", "wban"
    FROM "NEW_YORK_CITIBIKE_1"."NOAA_GSOD"."STATIONS"
    WHERE UPPER(TRIM("name")) LIKE '%CENTRAL PARK%'
),
weather_2018 AS (         -- daily 2018 weather for Central Park
    SELECT 
        TO_DATE(CONCAT(g."year",'-',LPAD(g."mo",2,'0'),'-',LPAD(g."da",2,'0'))) AS obs_date,
        CAST(g."temp" AS FLOAT)  AS temp,
        CAST(g."prcp" AS FLOAT)  AS prcp,
        CAST(g."wdsp" AS FLOAT)  AS wdsp
    FROM "NEW_YORK_CITIBIKE_1"."NOAA_GSOD"."GSOD2018" g
    JOIN central_park c
      ON g."stn"  = c."usaf"
     AND g."wban" = c."wban"
    WHERE g."temp" <> 9999.9    -- remove missing codes
      AND g."prcp" <> 99.99
      AND g."wdsp" <> 999.9
),
trips_2018 AS (           -- 2018 trips starting & ending inside ZIP 10019
    SELECT 
        t."usertype",
        TO_DATE(TO_TIMESTAMP(t."starttime" / 1000000)) AS trip_date
    FROM "NEW_YORK_CITIBIKE_1"."NEW_YORK_CITIBIKE"."CITIBIKE_TRIPS" t,
         zip_10019_geom z
    WHERE EXTRACT(year FROM TO_TIMESTAMP(t."starttime" / 1000000)) = 2018
      AND ST_WITHIN(
              TO_GEOGRAPHY('POINT(' || t."start_station_longitude" || ' ' || t."start_station_latitude" || ')'),
              z.geom
          )
      AND ST_WITHIN(
              TO_GEOGRAPHY('POINT(' || t."end_station_longitude"   || ' ' || t."end_station_latitude"   || ')'),
              z.geom
          )
)
SELECT 
    tr."usertype",
    ROUND(AVG(w.temp), 4) AS avg_temperature,
    ROUND(AVG(w.prcp), 4) AS avg_precipitation,
    ROUND(AVG(w.wdsp), 4) AS avg_wind_speed
FROM trips_2018 tr
JOIN weather_2018 w
  ON tr.trip_date = w.obs_date
GROUP BY tr."usertype"
ORDER BY avg_temperature DESC
LIMIT 1;