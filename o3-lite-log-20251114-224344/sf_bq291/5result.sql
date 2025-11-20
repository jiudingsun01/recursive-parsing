WITH /* ---------------------------------------------------------------------------
      CREATE A LIST OF ALL DATES IN JULY-2019 (GUARANTEES ROWS EVEN IF NO DATA)
     --------------------------------------------------------------------------- */
     july_days AS (
         SELECT DATEADD(day, seq4(), '2019-06-30') AS forecast_date
         FROM TABLE(GENERATOR(ROWCOUNT => 31))      -- 1-Jul-2019 … 31-Jul-2019
     ),

/* ---------------------------------------------------------------------------
   GFS RUNS CREATED DURING JULY-2019
   --------------------------------------------------------------------------- */
     gfs_runs AS (
         SELECT
             TO_TIMESTAMP_NTZ("creation_time"/1e6)                          AS creation_ts,
             DATE_TRUNC('day', TO_TIMESTAMP_NTZ("creation_time"/1e6))       AS creation_date,
             COALESCE(
                 TRY_TO_GEOGRAPHY("geography_polygon"),
                 TRY_TO_GEOGRAPHY("geography")
             )                                                              AS cell_geo,
             "forecast"
         FROM NOAA_GLOBAL_FORECAST_SYSTEM.NOAA_GLOBAL_FORECAST_SYSTEM."NOAA_GFS0P25"
         WHERE TO_TIMESTAMP_NTZ("creation_time"/1e6) >= '2019-07-01'
           AND TO_TIMESTAMP_NTZ("creation_time"/1e6) <  '2019-08-01'
           AND ("forecast" IS NOT NULL)
     ),

/* ---------------------------------------------------------------------------
   SELECT THE GRID CELLS THAT CONTAIN OUR POINT OF INTEREST (26.75 N, 51.5 E)
   --------------------------------------------------------------------------- */
     target_cells AS (
         SELECT *
         FROM gfs_runs
         WHERE cell_geo IS NOT NULL
           AND ST_CONTAINS(
                   cell_geo,
                   TO_GEOGRAPHY('POINT(51.5 26.75)')
               )
     ),

/* ---------------------------------------------------------------------------
   FLATTEN THE FORECAST ARRAY (JSON) INTO ONE ROW PER FORECAST HOUR
   --------------------------------------------------------------------------- */
     flat_fcst AS (
         SELECT
             t.creation_date,
             DATE( TO_TIMESTAMP_NTZ(f.value:"time"::NUMBER / 1000000) )      AS forecast_date,
             TO_TIMESTAMP_NTZ( f.value:"time"::NUMBER / 1000000 )            AS forecast_ts,
             f.value:"temperature_2m_above_ground"::FLOAT                    AS temp_c,
             COALESCE(f.value:"total_precipitation_surface"::FLOAT, 0)       AS precip_mm,
             f.value:"total_cloud_cover_entire_atmosphere"::FLOAT            AS cloud_cover_pct
         FROM target_cells AS t,
              LATERAL FLATTEN(INPUT => t."forecast") AS f
     ),

/* ---------------------------------------------------------------------------
   KEEP ONLY THOSE FORECAST HOURS THAT APPLY TO THE DAY AFTER THE MODEL RUN
   --------------------------------------------------------------------------- */
     next_day_fcst AS (
         SELECT *
         FROM flat_fcst
         WHERE forecast_date = DATEADD(day, 1, creation_date)
           AND forecast_date BETWEEN '2019-07-01' AND '2019-07-31'
     ),

/* ---------------------------------------------------------------------------
   DAILY AGGREGATION OF REQUIRED METRICS
   --------------------------------------------------------------------------- */
     daily_metrics AS (
         SELECT
             forecast_date,
             MAX(temp_c)                                                     AS max_temp_c,
             MIN(temp_c)                                                     AS min_temp_c,
             AVG(temp_c)                                                     AS avg_temp_c,
             SUM(precip_mm)                                                  AS total_precip_mm,
             AVG(CASE
                     WHEN EXTRACT(hour FROM forecast_ts) BETWEEN 10 AND 17
                     THEN cloud_cover_pct
                 END)                                                        AS avg_cloud_cover_10_17
         FROM next_day_fcst
         GROUP BY forecast_date
     )

/* ---------------------------------------------------------------------------
   FINAL OUTPUT: ONE ROW PER JULY-2019 DAY (LEFT JOIN TO ENSURE ROWS EXIST)
   --------------------------------------------------------------------------- */
SELECT
    d.forecast_date,
    ROUND(m.max_temp_c           , 4)                AS max_temperature_c,
    ROUND(m.min_temp_c           , 4)                AS min_temperature_c,
    ROUND(m.avg_temp_c           , 4)                AS avg_temperature_c,
    ROUND(m.total_precip_mm      , 4)                AS total_precipitation_mm,
    ROUND(m.avg_cloud_cover_10_17, 4)                AS avg_cloud_cover_10_17_pct,
    ROUND(CASE WHEN m.avg_temp_c <   0 THEN m.total_precip_mm ELSE 0 END, 4) AS total_snowfall_mm,
    ROUND(CASE WHEN m.avg_temp_c >= 0 THEN m.total_precip_mm ELSE 0 END, 4)  AS total_rainfall_mm
FROM july_days d
LEFT JOIN daily_metrics m
       ON m.forecast_date = d.forecast_date
ORDER BY d.forecast_date;