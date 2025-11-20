/*-------------------------------------------------------------
   ERCOT – Daily Market Dynamics Report
   Target Day : 2022-10-01  (ERCOT local clock – CDT)
--------------------------------------------------------------*/

WITH hours AS (          /* 24 hourly stamps for the day (local) */
    SELECT 
        DATEADD(hour, seq4(), TO_TIMESTAMP_NTZ('2022-10-01 00:00:00')) AS "TS_LOCAL"
    FROM TABLE(GENERATOR(ROWCOUNT => 24))
),

/* ------------------  Source Data  ------------------ */
price AS (
    SELECT
        "DATETIME"                           AS "TS_LOCAL",
        CAST("DALMP" AS FLOAT)               AS "DALMP",
        CAST("RTLMP" AS FLOAT)               AS "RTLMP"
    FROM YES_ENERGY__SAMPLE_DATA.YES_ENERGY_SAMPLE.DART_PRICES_SAMPLE
    WHERE "OBJECTID" = 10000697078          /* HB_NORTH */
      AND "RTFINAL" = 'Y'
      AND DATE("DATETIME") = '2022-10-01'
),

load_fcst AS (
    SELECT
        "DATETIME"                           AS "TS_LOCAL",
        CAST("VALUE" AS FLOAT)               AS "LOAD_FORECAST",
        "PUBLISHDATE"                        AS "LOAD_FCST_PUBDATE"
    FROM YES_ENERGY__SAMPLE_DATA.YES_ENERGY_SAMPLE.TS_FORECAST_SAMPLE
    WHERE "OBJECTID"   = 10000712973
      AND "DATATYPEID" = 19060              /* load forecast */
      AND DATE("DATETIME") = '2022-10-01'
),

load_act AS (
    SELECT
        "DATETIME"                           AS "TS_LOCAL",
        CAST("VALUE" AS FLOAT)               AS "RTLOAD"
    FROM YES_ENERGY__SAMPLE_DATA.YES_ENERGY_SAMPLE.TS_LOAD_SAMPLE
    WHERE "OBJECTID"   = 10000712973
      AND "DATATYPEID" = 9641               /* actual hourly load */
      AND DATE("DATETIME") = '2022-10-01'
),

wind_fcst AS (
    SELECT
        "DATETIME"                           AS "TS_LOCAL",
        CAST("VALUE" AS FLOAT)               AS "WIND_FCST",
        "PUBLISHDATE"                        AS "WIND_FCST_PUBDATE"
    FROM YES_ENERGY__SAMPLE_DATA.YES_ENERGY_SAMPLE.TS_FORECAST_SAMPLE
    WHERE "OBJECTID"   = 10000712973
      AND "DATATYPEID" = 9285               /* wind forecast */
      AND DATE("DATETIME") = '2022-10-01'
),

solar_fcst AS (
    SELECT
        "DATETIME"                           AS "TS_LOCAL",
        CAST("VALUE" AS FLOAT)               AS "SOLAR_FCST",
        "PUBLISHDATE"                        AS "SOLAR_FCST_PUBDATE"
    FROM YES_ENERGY__SAMPLE_DATA.YES_ENERGY_SAMPLE.TS_FORECAST_SAMPLE
    WHERE "OBJECTID"   = 10000712973
      AND "DATATYPEID" = 662                /* solar forecast */
      AND DATE("DATETIME") = '2022-10-01'
),

wind_act AS (
    SELECT
        "DATETIME"                           AS "TS_LOCAL",
        CAST("VALUE" AS FLOAT)               AS "WIND_GEN"
    FROM YES_ENERGY__SAMPLE_DATA.YES_ENERGY_SAMPLE.TS_GEN_SAMPLE
    WHERE "OBJECTID"   = 10000712973
      AND "DATATYPEID" = 16                 /* actual wind gen */
      AND DATE("DATETIME") = '2022-10-01'
),

solar_act AS (
    SELECT
        "DATETIME"                           AS "TS_LOCAL",
        CAST("VALUE" AS FLOAT)               AS "SOLAR_GEN"
    FROM YES_ENERGY__SAMPLE_DATA.YES_ENERGY_SAMPLE.TS_GEN_SAMPLE
    WHERE "OBJECTID"   = 10000712973
      AND "DATATYPEID" = 650                /* actual solar gen */
      AND DATE("DATETIME") = '2022-10-01'
)

/* ------------------  Final Report  ------------------ */
SELECT
    'ERCOT'                                                         AS "iso",
    h."TS_LOCAL"                                                    AS "datetime",
    'CDT'                                                           AS "timezone",
    CONVERT_TIMEZONE('America/Chicago', 'UTC', h."TS_LOCAL")        AS "datetime_utc",
    /* peak classification */
    CASE 
        WHEN DATE_PART('HOUR', h."TS_LOCAL") BETWEEN 7 AND 22 
             AND DATE_PART('DOW', h."TS_LOCAL") BETWEEN 1 AND 5
        THEN 1 ELSE 0 END                                           AS "wdpeak",
    CASE 
        WHEN DATE_PART('HOUR', h."TS_LOCAL") BETWEEN 7 AND 22 
             AND DATE_PART('DOW', h."TS_LOCAL") IN (0,6)
        THEN 1 ELSE 0 END                                           AS "wepeak",
    CASE 
        WHEN DATE_PART('HOUR', h."TS_LOCAL") BETWEEN 7 AND 22
        THEN 1 ELSE 0 END                                           AS "onpeak",
    CASE 
        WHEN DATE_PART('HOUR', h."TS_LOCAL") BETWEEN 7 AND 22
        THEN 0 ELSE 1 END                                           AS "offpeak",
    DATE_TRUNC('day', h."TS_LOCAL")                                 AS "marketday",
    /* pricing */
    'HB_NORTH'                                                      AS "price_node_name",
    10000697078                                                     AS "price_node_id",
    pr."DALMP"                                                      AS "dalmp",
    pr."RTLMP"                                                      AS "rtlmp",
    /* load zone */
    'ERCOT_SYSTEM'                                                  AS "load_zone_name",
    10000712973                                                     AS "load_zone_id",
    lf."LOAD_FORECAST"                                              AS "load_forecast",
    lf."LOAD_FCST_PUBDATE"                                          AS "load_forecast_publish_date",
    la."RTLOAD"                                                     AS "rtload",
    /* wind */
    wf."WIND_FCST"                                                  AS "wind_gen_forecast",
    wf."WIND_FCST_PUBDATE"                                          AS "wind_gen_forecast_publish_date",
    wa."WIND_GEN"                                                   AS "wind_gen",
    /* solar */
    sf."SOLAR_FCST"                                                 AS "solar_gen_forecast",
    sf."SOLAR_FCST_PUBDATE"                                         AS "solar_gen_forecast_publish_date",
    sa."SOLAR_GEN"                                                  AS "solar_gen",
    /* calculated net-load metrics */
    (lf."LOAD_FORECAST"
        - COALESCE(wf."WIND_FCST",0)
        - COALESCE(sf."SOLAR_FCST",0))                              AS "net_load_forecast",
    (la."RTLOAD"
        - COALESCE(wa."WIND_GEN",0)
        - COALESCE(sa."SOLAR_GEN",0))                               AS "net_load_real_time"
FROM hours h
LEFT JOIN price       pr ON h."TS_LOCAL" = pr."TS_LOCAL"
LEFT JOIN load_fcst   lf ON h."TS_LOCAL" = lf."TS_LOCAL"
LEFT JOIN load_act    la ON h."TS_LOCAL" = la."TS_LOCAL"
LEFT JOIN wind_fcst   wf ON h."TS_LOCAL" = wf."TS_LOCAL"
LEFT JOIN solar_fcst  sf ON h."TS_LOCAL" = sf."TS_LOCAL"
LEFT JOIN wind_act    wa ON h."TS_LOCAL" = wa."TS_LOCAL"
LEFT JOIN solar_act   sa ON h."TS_LOCAL" = sa."TS_LOCAL"
ORDER BY h."TS_LOCAL";