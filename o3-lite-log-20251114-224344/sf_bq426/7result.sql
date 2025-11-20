WITH zip_10019 AS (   -- geometry for ZIP Code 10019
    SELECT 
        TO_GEOGRAPHY("zip_code_geom") AS geom
    FROM NEW_YORK_CITIBIKE_1.GEO_US_BOUNDARIES.ZIP_CODES
    WHERE "zip_code" = '10019'
),
central_park_station AS (     -- Central Park GSOD station identifiers
    SELECT DISTINCT 
        TRIM("usaf") AS stn ,
        TRIM("wban") AS wban
    FROM NEW_YORK_CITIBIKE_1.NOAA_GSOD.STATIONS
    WHERE UPPER("name") LIKE '%CENTRAL PARK%'
),
weather_2018 AS (             -- daily 2018 weather for Central Park
    SELECT
        TO_DATE( "year" || '-' || LPAD("mo",2,'0') || '-' || LPAD("da",2,'0') ) AS weather_date ,
        CASE WHEN "temp" < 9999    THEN "temp"                  END  AS temp ,   -- °F
        CASE WHEN "prcp" < 99.99   THEN "prcp"                  END  AS prcp ,   -- inches
        CASE WHEN TRY_TO_NUMBER("wdsp") IS NOT NULL 
                  AND TRY_TO_NUMBER("wdsp") < 999.9 
             THEN TRY_TO_NUMBER("wdsp") END                    AS wdsp           -- knots
    FROM NEW_YORK_CITIBIKE_1.NOAA_GSOD.GSOD2018 g
    JOIN central_park_station s
      ON g."stn" = s.stn
     AND g."wban" = s.wban
),
trips_2018_zip AS (            -- trips in 2018 that start & end within ZIP 10019
    SELECT
        t."usertype" ,
        DATE_TRUNC('day',
            TO_TIMESTAMP_NTZ( t."starttime" / 1000000 )         -- microseconds → seconds
        ) AS trip_date
    FROM NEW_YORK_CITIBIKE_1.NEW_YORK_CITIBIKE.CITIBIKE_TRIPS t
    CROSS JOIN zip_10019 z
    WHERE ST_WITHIN( ST_POINT( t."start_station_longitude", t."start_station_latitude" ), z.geom )
      AND ST_WITHIN( ST_POINT( t."end_station_longitude"  , t."end_station_latitude"   ), z.geom )
      AND YEAR( TO_TIMESTAMP_NTZ( t."starttime" / 1000000 ) ) = 2018
),
trips_weather AS (             -- join trips with same-day weather
    SELECT
        tr."usertype" ,
        w.temp ,
        w.prcp ,
        w.wdsp
    FROM trips_2018_zip tr
    JOIN weather_2018  w
      ON tr.trip_date = w.weather_date
)
SELECT
    "usertype"                                  AS user_type ,
    ROUND( AVG(temp) , 4 )                      AS avg_temperature_f ,
    ROUND( AVG(prcp) , 4 )                      AS avg_precipitation_in ,
    ROUND( AVG(wdsp) , 4 )                      AS avg_wind_speed_knots
FROM trips_weather
GROUP BY "usertype"
ORDER BY avg_temperature_f DESC
LIMIT 1;