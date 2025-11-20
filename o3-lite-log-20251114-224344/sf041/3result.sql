/*-----------------------------------------------------------
 ERCOT – Daily Market Dynamics Report
 Date: 1-Oct-2022  (ERCOT local clock)
-----------------------------------------------------------*/
WITH
/*------------------------------------------------------------------
1)  Create 24-hour time-grid for 1-Oct-2022 (local CPT clock)
------------------------------------------------------------------*/
hrs AS (
    SELECT 
        DATEADD(hour, seq4(), '2022-10-01 00:00:00'::TIMESTAMP_NTZ) AS "DT_LOCAL"
    FROM TABLE(GENERATOR(ROWCOUNT => 24))
),
market_hrs AS (
    SELECT
        'ERCOT'                                             AS "ISO",
        'CPT'                                               AS "TIMEZONE",
        h."DT_LOCAL",
        CONVERT_TIMEZONE('America/Chicago','UTC',h."DT_LOCAL")     AS "DATETIME_UTC",
        /* Peak classifications (typical ERCOT convention) */
        CASE 
            WHEN DAYOFWEEKISO(h."DT_LOCAL") BETWEEN 1 AND 5  /* Mon-Fri */
                 AND EXTRACT(hour FROM h."DT_LOCAL") BETWEEN 7 AND 21 
            THEN 1 ELSE 0 END                               AS "ONPEAK",
        CASE 
            WHEN DAYOFWEEKISO(h."DT_LOCAL") BETWEEN 1 AND 5  
                 AND EXTRACT(hour FROM h."DT_LOCAL") BETWEEN 7 AND 21 
            THEN 0 ELSE 1 END                               AS "OFFPEAK",
        CASE 
            WHEN DAYOFWEEKISO(h."DT_LOCAL") IN (6,7)         /* Sat/Sun */
                 AND EXTRACT(hour FROM h."DT_LOCAL") BETWEEN 7 AND 21 
            THEN 1 ELSE 0 END                               AS "WEPEAK",
        CASE 
            WHEN DAYOFWEEKISO(h."DT_LOCAL") BETWEEN 1 AND 5  
                 AND EXTRACT(hour FROM h."DT_LOCAL") BETWEEN 7 AND 21 
            THEN 1 ELSE 0 END                               AS "WDPEAK"
    FROM hrs h
),
/*------------------------------------------------------------------
2)  Day-Ahead & Real-Time prices (OBJECTID 10000697078)
------------------------------------------------------------------*/
prices AS (
    SELECT
        DATE_TRUNC('hour',"DATETIME")                       AS "HR",
        AVG("DALMP")                                        AS "DALMP",
        AVG("RTLMP")                                        AS "RTLMP"
    FROM YES_ENERGY__SAMPLE_DATA.YES_ENERGY_SAMPLE."DART_PRICES_SAMPLE"
    WHERE "OBJECTID" = 10000697078
      AND CAST("DATETIME" AS DATE) = '2022-10-01'
    GROUP BY 1
),
/*------------------------------------------------------------------
3)  Load forecast (DATATYPEID 19060) – OBJECTID 10000712973
------------------------------------------------------------------*/
load_fcst AS (
    SELECT
        DATE_TRUNC('hour',"DATETIME")                       AS "HR",
        AVG("VALUE")                                        AS "LOAD_FORECAST",
        MAX("PUBLISHDATE")                                  AS "LOAD_FCST_PUBLISH_DATE"
    FROM YES_ENERGY__SAMPLE_DATA.YES_ENERGY_SAMPLE."TS_FORECAST_SAMPLE"
    WHERE "OBJECTID"   = 10000712973
      AND "DATATYPEID" = 19060
      AND CAST("DATETIME" AS DATE) = '2022-10-01'
    GROUP BY 1
),
/*------------------------------------------------------------------
4)  Actual load  – OBJECTID 10000712973  (union of RT & hourly actuals)
------------------------------------------------------------------*/
load_rt AS (
    SELECT "HR",
           AVG("VAL") AS "RTLOAD"
    FROM (
          /* RT 5-min loads aggregated to hour */
          SELECT DATE_TRUNC('hour',"DATETIME") AS "HR",
                 CAST("LOAD" AS NUMBER)        AS "VAL"
          FROM   YES_ENERGY__SAMPLE_DATA.YES_ENERGY_SAMPLE."RT_LOADS_SAMPLE"
          WHERE  "OBJECTID" = 10000712973
            AND  CAST("DATETIME" AS DATE) = '2022-10-01'
          UNION ALL
          /* Hourly actual loads table */
          SELECT DATE_TRUNC('hour',"DATETIME") AS "HR",
                 "VALUE"                       AS "VAL"
          FROM   YES_ENERGY__SAMPLE_DATA.YES_ENERGY_SAMPLE."TS_LOAD_SAMPLE"
          WHERE  "OBJECTID" = 10000712973
            AND  "DATATYPEID" = 9641
            AND  CAST("DATETIME" AS DATE) = '2022-10-01'
    )
    GROUP BY "HR"
),
/*------------------------------------------------------------------
5)  Wind generation  (forecast id 9285, actual id 16) – OBJECTID 10000712973
------------------------------------------------------------------*/
wind_fcst AS (
    SELECT
        DATE_TRUNC('hour',"DATETIME")                       AS "HR",
        AVG("VALUE")                                        AS "WIND_GEN_FORECAST",
        MAX("PUBLISHDATE")                                  AS "WIND_FCST_PUBLISH_DATE"
    FROM YES_ENERGY__SAMPLE_DATA.YES_ENERGY_SAMPLE."TS_FORECAST_SAMPLE"
    WHERE "OBJECTID"   = 10000712973
      AND "DATATYPEID" = 9285
      AND CAST("DATETIME" AS DATE) = '2022-10-01'
    GROUP BY 1
),
wind_rt AS (
    SELECT
        DATE_TRUNC('hour',"DATETIME")                       AS "HR",
        AVG("VALUE")                                        AS "WIND_GEN"
    FROM YES_ENERGY__SAMPLE_DATA.YES_ENERGY_SAMPLE."TS_GEN_SAMPLE"
    WHERE "OBJECTID"   = 10000712973
      AND "DATATYPEID" = 16
      AND CAST("DATETIME" AS DATE) = '2022-10-01'
    GROUP BY 1
),
/*------------------------------------------------------------------
6)  Solar generation  (forecast id 662, actual id 650) – OBJECTID 10000712973
------------------------------------------------------------------*/
solar_fcst AS (
    SELECT
        DATE_TRUNC('hour',"DATETIME")                       AS "HR",
        AVG("VALUE")                                        AS "SOLAR_GEN_FORECAST",
        MAX("PUBLISHDATE")                                  AS "SOLAR_FCST_PUBLISH_DATE"
    FROM YES_ENERGY__SAMPLE_DATA.YES_ENERGY_SAMPLE."TS_FORECAST_SAMPLE"
    WHERE "OBJECTID"   = 10000712973
      AND "DATATYPEID" = 662
      AND CAST("DATETIME" AS DATE) = '2022-10-01'
    GROUP BY 1
),
solar_rt AS (
    SELECT
        DATE_TRUNC('hour',"DATETIME")                       AS "HR",
        AVG("VALUE")                                        AS "SOLAR_GEN"
    FROM YES_ENERGY__SAMPLE_DATA.YES_ENERGY_SAMPLE."TS_GEN_SAMPLE"
    WHERE "OBJECTID"   = 10000712973
      AND "DATATYPEID" = 650
      AND CAST("DATETIME" AS DATE) = '2022-10-01'
    GROUP BY 1
)
/*------------------------------------------------------------------
7)  Final assembly
------------------------------------------------------------------*/
SELECT
    mh."ISO"                                   AS "iso",
    mh."DT_LOCAL"                              AS "datetime",
    mh."TIMEZONE"                              AS "timezone",
    mh."DATETIME_UTC"                          AS "datetime_utc",
    mh."ONPEAK",
    mh."OFFPEAK",
    mh."WEPEAK",
    mh."WDPEAK",
    pr."DALMP"                                 AS "dalmp",
    pr."RTLMP"                                 AS "rtlmp",
    lf."LOAD_FORECAST",
    lf."LOAD_FCST_PUBLISH_DATE",
    lr."RTLOAD",
    wf."WIND_GEN_FORECAST",
    wf."WIND_FCST_PUBLISH_DATE",
    wr."WIND_GEN",
    sf."SOLAR_GEN_FORECAST",
    sf."SOLAR_FCST_PUBLISH_DATE",
    sr."SOLAR_GEN",
    /* Net-load calculations */
    (lf."LOAD_FORECAST"
        - COALESCE(wf."WIND_GEN_FORECAST",0)
        - COALESCE(sf."SOLAR_GEN_FORECAST",0)
    )                                           AS "net_load_forecast",
    (lr."RTLOAD"
        - COALESCE(wr."WIND_GEN",0)
        - COALESCE(sr."SOLAR_GEN",0)
    )                                           AS "net_load_real_time"
FROM      market_hrs  mh
LEFT JOIN prices      pr ON pr."HR" = mh."DT_LOCAL"
LEFT JOIN load_fcst   lf ON lf."HR" = mh."DT_LOCAL"
LEFT JOIN load_rt     lr ON lr."HR" = mh."DT_LOCAL"
LEFT JOIN wind_fcst   wf ON wf."HR" = mh."DT_LOCAL"
LEFT JOIN wind_rt     wr ON wr."HR" = mh."DT_LOCAL"
LEFT JOIN solar_fcst  sf ON sf."HR" = mh."DT_LOCAL"
LEFT JOIN solar_rt    sr ON sr."HR" = mh."DT_LOCAL"
ORDER BY  mh."DT_LOCAL";