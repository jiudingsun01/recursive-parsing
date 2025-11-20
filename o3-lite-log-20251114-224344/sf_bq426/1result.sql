WITH central_park_station AS (
    /* Identify the Central Park weather station codes                               */
    SELECT DISTINCT 
           "usaf"                 AS "stn",
           "wban"
    FROM   NEW_YORK_CITIBIKE_1.NOAA_GSOD.STATIONS
    WHERE  UPPER(TRIM("name")) LIKE '%CENTRAL PARK%'
),
weather_2018 AS (
    /* Daily weather readings for Central Park during 2018                           */
    SELECT  TO_DATE("year" || '-' || LPAD("mo",2,'0') || '-' || LPAD("da",2,'0'))   AS "wdate",
            CAST("temp" AS FLOAT)                                                   AS "temp",
            CAST("prcp" AS FLOAT)                                                   AS "prcp",
            CAST("wdsp" AS FLOAT)                                                   AS "wdsp"
    FROM    NEW_YORK_CITIBIKE_1.NOAA_GSOD.GSOD2018   g
    JOIN    central_park_station                     cp
           ON g."stn"  = cp."stn"
          AND g."wban" = cp."wban"
),
zip_10019 AS (
    /* GEOGRAPHY geometry for ZIP Code 10019                                         */
    SELECT  TO_GEOGRAPHY("zip_code_geom") AS "geom"
    FROM    NEW_YORK_CITIBIKE_1.GEO_US_BOUNDARIES.ZIP_CODES
    WHERE   "zip_code" = '10019'
),
trips_10019_2018 AS (
    /* Trips that BOTH start and finish in ZIP 10019 during calendar year 2018       */
    SELECT  t."usertype",
            TO_DATE(TO_TIMESTAMP_NTZ(t."starttime" / 1000000))  AS "trip_date"
    FROM    NEW_YORK_CITIBIKE_1.NEW_YORK_CITIBIKE.CITIBIKE_TRIPS  t,
            zip_10019                                             z
    WHERE   YEAR(TO_TIMESTAMP_NTZ(t."starttime" / 1000000)) = 2018
      AND   ST_WITHIN(
                TO_GEOGRAPHY('POINT(' || t."start_station_longitude" || ' ' || t."start_station_latitude" || ')'),
                z."geom")
      AND   ST_WITHIN(
                TO_GEOGRAPHY('POINT(' || t."end_station_longitude"   || ' ' || t."end_station_latitude"   || ')'),
                z."geom")
)
SELECT  tr."usertype"                                                        AS "user_type",
        ROUND(AVG(w."temp"), 4)                                              AS "avg_temperature_f",
        ROUND(AVG(w."prcp"), 4)                                              AS "avg_precipitation_in",
        ROUND(AVG(w."wdsp"), 4)                                              AS "avg_wind_speed_knots"
FROM        trips_10019_2018   tr
INNER JOIN  weather_2018       w
        ON  w."wdate" = tr."trip_date"
GROUP BY    tr."usertype"
ORDER BY    "avg_temperature_f" DESC
LIMIT 1;