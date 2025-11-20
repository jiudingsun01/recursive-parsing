/*--------------------------------------------------------------------
   ERCOT  –  DAILY  MARKET-DYNAMICS REPORT
   Target day :  2022-10-01   (ERCOT local clock – America/Chicago)
--------------------------------------------------------------------*/
WITH
/*====================================================================
  1.  Hourly calendar for 2022-10-01 with peak/off-peak flags
====================================================================*/
"cal" AS (
    SELECT
        DATEADD(hour, seq4(), '2022-10-01 00:00:00'::timestamp_ntz)      AS "DATETIME",            -- local
        'America/Chicago'                                               AS "TIMEZONE_NAME",
        'CDT'                                                           AS "TIMEZONE",            -- still DST
        CONVERT_TIMEZONE('America/Chicago', 'UTC',
                         DATEADD(hour, seq4(), '2022-10-01 00:00:00'::timestamp_ntz))
                                                                       AS "DATETIME_UTC",
        /* weekday / weekend flags */
        CASE
            WHEN DAYOFWEEK(DATEADD(hour, seq4(), '2022-10-01 00:00:00'::timestamp_ntz)) IN (1,2,3,4,5)
                 AND DATE_PART('hour', DATEADD(hour, seq4(), '2022-10-01 00:00:00'::timestamp_ntz)) BETWEEN 7 AND 21
            THEN 1 ELSE 0
        END                                                             AS "WDPEAK",
        CASE
            WHEN DAYOFWEEK(DATEADD(hour, seq4(), '2022-10-01 00:00:00'::timestamp_ntz)) IN (0,6)
                 AND DATE_PART('hour', DATEADD(hour, seq4(), '2022-10-01 00:00:00'::timestamp_ntz)) BETWEEN 7 AND 21
            THEN 1 ELSE 0
        END                                                             AS "WEPEAK"
    FROM TABLE(GENERATOR(ROWCOUNT => 24))
),
"imt" AS (  -- add ONPEAK / OFFPEAK columns
    SELECT
        "DATETIME",
        "TIMEZONE",
        "DATETIME_UTC",
        "WDPEAK",
        "WEPEAK",
        CASE WHEN "WDPEAK" = 1 OR "WEPEAK" = 1 THEN 1 ELSE 0 END        AS "ONPEAK",
        CASE WHEN "WDPEAK" = 1 OR "WEPEAK" = 1 THEN 0 ELSE 1 END        AS "OFFPEAK"
    FROM "cal"
),

/*====================================================================
  2.  Day-Ahead & Real-Time prices for price-node OBJECTID 10000697078
====================================================================*/
"prices" AS (
    SELECT
        "DATETIME",
        MAX("DALMP") AS "DALMP",
        MAX("RTLMP") AS "RTLMP"
    FROM YES_ENERGY__SAMPLE_DATA.YES_ENERGY_SAMPLE."DART_PRICES_SAMPLE"
    WHERE "OBJECTID" = 10000697078
      AND DATE("DATETIME") = '2022-10-01'
    GROUP BY "DATETIME"
),

/*====================================================================
  3.  Latest load forecast  (datatypeid 19060)  OBJECTID 10000712973
====================================================================*/
"load_forecast" AS (
    SELECT * FROM (
        SELECT
            "DATETIME",
            "VALUE"          AS "LOAD_FORECAST",
            "PUBLISHDATE"    AS "LOAD_FORECAST_PUBLISH_DATE",
            ROW_NUMBER() OVER (PARTITION BY "DATETIME"
                               ORDER BY "PUBLISHDATE" DESC)  AS rn
        FROM YES_ENERGY__SAMPLE_DATA.YES_ENERGY_SAMPLE."TS_FORECAST_SAMPLE"
        WHERE "OBJECTID"   = 10000712973
          AND "DATATYPEID" = 19060
          AND DATE("DATETIME") = '2022-10-01'
    ) WHERE rn = 1
),

/*====================================================================
  4.  Latest wind & solar generation forecasts
====================================================================*/
"wind_forecast" AS (
    SELECT * FROM (
        SELECT
            "DATETIME",
            "VALUE"          AS "WIND_GEN_FORECAST",
            "PUBLISHDATE"    AS "WIND_GEN_FORECAST_PUBLISH_DATE",
            ROW_NUMBER() OVER (PARTITION BY "DATETIME"
                               ORDER BY "PUBLISHDATE" DESC)  AS rn
        FROM YES_ENERGY__SAMPLE_DATA.YES_ENERGY_SAMPLE."TS_FORECAST_SAMPLE"
        WHERE "OBJECTID"   = 10000712973
          AND "DATATYPEID" = 9285      -- wind forecast
          AND DATE("DATETIME") = '2022-10-01'
    ) WHERE rn = 1
),
"solar_forecast" AS (
    SELECT * FROM (
        SELECT
            "DATETIME",
            "VALUE"          AS "SOLAR_GEN_FORECAST",
            "PUBLISHDATE"    AS "SOLAR_GEN_FORECAST_PUBLISH_DATE",
            ROW_NUMBER() OVER (PARTITION BY "DATETIME"
                               ORDER BY "PUBLISHDATE" DESC)  AS rn
        FROM YES_ENERGY__SAMPLE_DATA.YES_ENERGY_SAMPLE."TS_FORECAST_SAMPLE"
        WHERE "OBJECTID"   = 10000712973
          AND "DATATYPEID" = 662       -- solar forecast
          AND DATE("DATETIME") = '2022-10-01'
    ) WHERE rn = 1
),

/*====================================================================
  5.  Real-time load (RTLOAD)  –  hourly
====================================================================*/
"rtload" AS (
    SELECT
        "DATETIME",
        "RTLOAD"
    FROM YES_ENERGY__SAMPLE_DATA.YES_ENERGY_SAMPLE."DART_LOADS_SAMPLE"
    WHERE "OBJECTID" = 10000712973
      AND DATE("DATETIME") = '2022-10-01'
),

/*====================================================================
  6.  Actual wind & solar generation  –  hourly averages
====================================================================*/
"wind_gen" AS (
    SELECT
        DATE_TRUNC('hour',"DATETIME")  AS "DATETIME",
        AVG("VALUE")                   AS "WIND_GEN"
    FROM YES_ENERGY__SAMPLE_DATA.YES_ENERGY_SAMPLE."TS_GEN_SAMPLE"
    WHERE "OBJECTID"   = 10000712973
      AND "DATATYPEID" = 16            -- actual wind generation
      AND DATE("DATETIME") = '2022-10-01'
    GROUP BY DATE_TRUNC('hour',"DATETIME")
),
"solar_gen" AS (
    SELECT
        DATE_TRUNC('hour',"DATETIME")  AS "DATETIME",
        AVG("VALUE")                   AS "SOLAR_GEN"
    FROM YES_ENERGY__SAMPLE_DATA.YES_ENERGY_SAMPLE."TS_GEN_SAMPLE"
    WHERE "OBJECTID"   = 10000712973
      AND "DATATYPEID" = 650           -- actual solar generation
      AND DATE("DATETIME") = '2022-10-01'
    GROUP BY DATE_TRUNC('hour',"DATETIME")
),

/*====================================================================
  7.  Static look-ups for descriptive names
====================================================================*/
"pnode" AS (
    SELECT
        "OBJECTID",
        "PNODENAME"  AS "PRICE_NODE_NAME"
    FROM YES_ENERGY__SAMPLE_DATA.YES_ENERGY_SAMPLE."PRICE_NODES_SAMPLE"
    WHERE "OBJECTID" = 10000697078
),
"lzone" AS (
    SELECT
        "OBJECTID",
        "OBJECTNAME" AS "LOAD_ZONE_NAME"
    FROM YES_ENERGY__SAMPLE_DATA.YES_ENERGY_SAMPLE."DS_OBJECT_LIST_SAMPLE"
    WHERE "OBJECTID" = 10000712973
)

/*====================================================================
  8.  FINAL REPORT
====================================================================*/
SELECT
    'ERCOT'                                                     AS "ISO",
    im."DATETIME",
    im."TIMEZONE",
    im."DATETIME_UTC",
    im."ONPEAK",
    im."OFFPEAK",
    im."WEPEAK",
    im."WDPEAK",

    pn."PRICE_NODE_NAME",
    pn."OBJECTID"                                               AS "PRICE_NODE_ID",
    pr."DALMP",
    pr."RTLMP",

    lz."LOAD_ZONE_NAME",
    lz."OBJECTID"                                               AS "LOAD_ZONE_ID",

    lf."LOAD_FORECAST",
    lf."LOAD_FORECAST_PUBLISH_DATE",
    rl."RTLOAD",

    wf."WIND_GEN_FORECAST",
    wf."WIND_GEN_FORECAST_PUBLISH_DATE",
    wg."WIND_GEN",

    sf."SOLAR_GEN_FORECAST",
    sf."SOLAR_GEN_FORECAST_PUBLISH_DATE",
    sg."SOLAR_GEN",

    /* Net-load metrics */
    (lf."LOAD_FORECAST"
         - COALESCE(wf."WIND_GEN_FORECAST",0)
         - COALESCE(sf."SOLAR_GEN_FORECAST",0))                 AS "NET_LOAD_FORECAST",

    (rl."RTLOAD"
         - COALESCE(wg."WIND_GEN",0)
         - COALESCE(sg."SOLAR_GEN",0))                          AS "NET_LOAD_REAL_TIME"

FROM "imt"                 AS im
LEFT JOIN "prices"         AS pr ON pr."DATETIME" = im."DATETIME"
LEFT JOIN "load_forecast"  AS lf ON lf."DATETIME" = im."DATETIME"
LEFT JOIN "rtload"         AS rl ON rl."DATETIME" = im."DATETIME"
LEFT JOIN "wind_forecast"  AS wf ON wf."DATETIME" = im."DATETIME"
LEFT JOIN "solar_forecast" AS sf ON sf."DATETIME" = im."DATETIME"
LEFT JOIN "wind_gen"       AS wg ON wg."DATETIME" = im."DATETIME"
LEFT JOIN "solar_gen"      AS sg ON sg."DATETIME" = im."DATETIME"
CROSS JOIN "pnode"         AS pn
CROSS JOIN "lzone"         AS lz
ORDER BY im."DATETIME";