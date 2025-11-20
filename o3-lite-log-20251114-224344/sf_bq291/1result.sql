/*---------------------------------------------------------------------------
  Daily weather summary (forecasts issued in July-2019 for the following day)
  for the grid-cell that is closest to 26.75 N , 51.50 E
---------------------------------------------------------------------------*/
WITH
/* reference point ----------------------------------------------------------*/
ref_point AS (
    SELECT TO_GEOGRAPHY('POINT(51.5 26.75)') AS geom
),

/* model runs created in July-2019 -----------------------------------------*/
july_runs AS (
    SELECT *
    FROM NOAA_GLOBAL_FORECAST_SYSTEM.NOAA_GLOBAL_FORECAST_SYSTEM."NOAA_GFS0P25"
    WHERE TO_DATE( TO_TIMESTAMP_NTZ( "creation_time" / 1000000 ) )
          BETWEEN '2019-07-01' AND '2019-07-31'
),

/* identify the single grid-cell (geography) nearest to the reference point */
nearest_cell AS (
    SELECT "geography"
    FROM   july_runs j , ref_point p
    QUALIFY ROW_NUMBER() OVER (
                ORDER BY ST_DISTANCE( TO_GEOGRAPHY(j."geography") , p.geom )
            ) = 1
),

/* explode hourly forecasts for that grid-cell -----------------------------*/
hourly AS (
    SELECT
        /* calendar day the forecast hour refers to */
        TO_DATE( TO_TIMESTAMP_NTZ( (f.value:"time"::NUMBER) / 1000000 ) )
            AS forecast_date ,

        /* hour of day (0-23) */
        EXTRACT( HOUR
                 FROM TO_TIMESTAMP_NTZ( (f.value:"time"::NUMBER) / 1000000 )
               )                                        AS forecast_hour ,

        /* meteorological variables */
        (f.value:"temperature_2m_above_ground"          ::DOUBLE) AS temp_c ,
        (f.value:"total_precipitation_surface"          ::DOUBLE) AS precip_mm ,
        (f.value:"total_cloud_cover_entire_atmosphere"  ::DOUBLE) AS cloud_pct
    FROM
        july_runs   j
        JOIN nearest_cell nc
             ON j."geography" = nc."geography"
        , LATERAL FLATTEN( INPUT => j."forecast" )       f
    WHERE
          /* keep only hours that belong to the calendar day
             AFTER the model run was issued */
          TO_DATE( TO_TIMESTAMP_NTZ( (f.value:"time"::NUMBER) / 1000000 ) )
              = DATEADD( DAY , 1 ,
                         TO_DATE( TO_TIMESTAMP_NTZ( j."creation_time" / 1000000 ) )
                       )
),

/* aggregate to daily level -----------------------------------------------*/
daily AS (
    SELECT
        forecast_date ,

        MAX( temp_c )                                        AS max_temp_c ,
        MIN( temp_c )                                        AS min_temp_c ,
        AVG( temp_c )                                        AS avg_temp_c ,

        SUM( COALESCE( precip_mm , 0 ) )                     AS total_precip_mm ,

        AVG( CASE WHEN forecast_hour BETWEEN 10 AND 17
                  THEN cloud_pct
             END )                                           AS avg_cloud_cover_10_17
    FROM   hourly
    GROUP  BY forecast_date
)

/* final presentation ------------------------------------------------------*/
SELECT
    forecast_date                                                    ,

    ROUND( max_temp_c              , 4 ) AS max_temperature_c ,
    ROUND( min_temp_c              , 4 ) AS min_temperature_c ,
    ROUND( avg_temp_c              , 4 ) AS avg_temperature_c ,

    ROUND( total_precip_mm         , 4 ) AS total_precipitation_mm ,

    ROUND( avg_cloud_cover_10_17   , 4 ) AS avg_cloud_cover_pct_10am_5pm ,

    /* classify precipitation by daily mean temperature (°F) */
    ROUND(
        CASE WHEN (avg_temp_c * 9 / 5 + 32) < 32
             THEN total_precip_mm
             ELSE 0
        END , 4)                                             AS total_snowfall_mm ,

    ROUND(
        CASE WHEN (avg_temp_c * 9 / 5 + 32) >= 32
             THEN total_precip_mm
             ELSE 0
        END , 4)                                             AS total_rainfall_mm
FROM   daily
ORDER  BY forecast_date;