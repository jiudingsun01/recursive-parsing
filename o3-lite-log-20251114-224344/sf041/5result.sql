/*  ERCOT  –  Daily Market Dynamics Report
    Date: 2022-10-01 (local CPT – ERCOT)
    ------------------------------------------------------------
    Produces 24 hourly rows even if some source tables are sparse.
*/

WITH
/* ------------------------------------------------------------
   1.  Base 24-hour template for 2022-10-01 (local CPT)
------------------------------------------------------------ */
hours AS (
    SELECT
        DATEADD(hour, seq4(), TO_TIMESTAMP_NTZ('2022-10-01 00:00:00')) AS "DATETIME"
    FROM TABLE(GENERATOR(ROWCOUNT => 24))
),

/* ------------------------------------------------------------
   2.  Peak / Off-peak flags (in case ISO calendar missing)
------------------------------------------------------------ */
peak_flags AS (
    SELECT
        h."DATETIME",
        CASE 
            WHEN DAYOFWEEK(h."DATETIME") BETWEEN 1 AND 5        -- Mon-Fri
             AND HOUR(h."DATETIME") BETWEEN 7 AND 22             -- 07-22 CPT
            THEN 1 ELSE 0 END                                    AS "WDPEAK",
        CASE 
            WHEN DAYOFWEEK(h."DATETIME") IN (0,6)                -- Sat/Sun
             AND HOUR(h."DATETIME") BETWEEN 7 AND 22 
            THEN 1 ELSE 0 END                                    AS "WEPEAK"
    FROM hours h
),
flags AS (
    SELECT
        "DATETIME",
        "WDPEAK",
        "WEPEAK",
        ("WDPEAK" + "WEPEAK")                      AS "ONPEAK",
        1 - ("WDPEAK" + "WEPEAK")                  AS "OFFPEAK",
        TO_DATE("DATETIME")                        AS "MARKETDAY"
    FROM peak_flags
),

/* ------------------------------------------------------------
   3.  Prices  (price-node 10000697078  –  HB_NORTH)
------------------------------------------------------------ */
prices AS (
    SELECT
        "DATETIME",
        "DALMP",
        "RTLMP"
    FROM YES_ENERGY__SAMPLE_DATA.YES_ENERGY_SAMPLE.DART_PRICES_SAMPLE
    WHERE "OBJECTID" = 10000697078
      AND TO_DATE("DATETIME") = '2022-10-01'
      AND "RTFINAL" = 'Y'
),

/* ------------------------------------------------------------
   4.  Load forecast (datatypeid 19060)  – latest per hour
------------------------------------------------------------ */
load_fc_raw AS (
    SELECT
        "DATETIME",
        "VALUE",
        "PUBLISHDATE",
        ROW_NUMBER() OVER (PARTITION BY "DATETIME" 
                           ORDER BY "PUBLISHDATE" DESC) AS rn
    FROM YES_ENERGY__SAMPLE_DATA.YES_ENERGY_SAMPLE.TS_FORECAST_SAMPLE
    WHERE "OBJECTID"   = 10000712973
      AND "DATATYPEID" = 19060
      AND TO_DATE("DATETIME") = '2022-10-01'
),
load_fc AS (
    SELECT "DATETIME","VALUE","PUBLISHDATE"
    FROM   load_fc_raw
    WHERE  rn = 1
),

/* ------------------------------------------------------------
   5.  Wind & Solar forecasts  – latest per hour
------------------------------------------------------------ */
wind_fc_raw AS (
    SELECT
        "DATETIME","VALUE","PUBLISHDATE",
        ROW_NUMBER() OVER (PARTITION BY "DATETIME"
                           ORDER BY "PUBLISHDATE" DESC) AS rn
    FROM YES_ENERGY__SAMPLE_DATA.YES_ENERGY_SAMPLE.TS_FORECAST_SAMPLE
    WHERE "OBJECTID"   = 10000712973
      AND "DATATYPEID" = 9285          -- wind forecast
      AND TO_DATE("DATETIME") = '2022-10-01'
), wind_fc AS (
    SELECT "DATETIME","VALUE","PUBLISHDATE"
    FROM   wind_fc_raw WHERE rn = 1
),

solar_fc_raw AS (
    SELECT
        "DATETIME","VALUE","PUBLISHDATE",
        ROW_NUMBER() OVER (PARTITION BY "DATETIME"
                           ORDER BY "PUBLISHDATE" DESC) AS rn
    FROM YES_ENERGY__SAMPLE_DATA.YES_ENERGY_SAMPLE.TS_FORECAST_SAMPLE
    WHERE "OBJECTID"   = 10000712973
      AND "DATATYPEID" = 662            -- solar forecast
      AND TO_DATE("DATETIME") = '2022-10-01'
), solar_fc AS (
    SELECT "DATETIME","VALUE","PUBLISHDATE"
    FROM   solar_fc_raw WHERE rn = 1
),

/* ------------------------------------------------------------
   6.  Real-time load (datatypeid 9641)
------------------------------------------------------------ */
rt_load AS (
    SELECT "DATETIME","VALUE"
    FROM YES_ENERGY__SAMPLE_DATA.YES_ENERGY_SAMPLE.TS_LOAD_SAMPLE
    WHERE "OBJECTID"   = 10000712973
      AND "DATATYPEID" = 9641
      AND TO_DATE("DATETIME") = '2022-10-01'
),

/* ------------------------------------------------------------
   7.  Wind & Solar actual generation
------------------------------------------------------------ */
wind_gen AS (
    SELECT "DATETIME","VALUE"
    FROM YES_ENERGY__SAMPLE_DATA.YES_ENERGY_SAMPLE.TS_GEN_SAMPLE
    WHERE "OBJECTID"   = 10000712973
      AND "DATATYPEID" = 16             -- wind actual
      AND TO_DATE("DATETIME") = '2022-10-01'
),
solar_gen AS (
    SELECT "DATETIME","VALUE"
    FROM YES_ENERGY__SAMPLE_DATA.YES_ENERGY_SAMPLE.TS_GEN_SAMPLE
    WHERE "OBJECTID"   = 10000712973
      AND "DATATYPEID" = 650            -- solar actual
      AND TO_DATE("DATETIME") = '2022-10-01'
),

/* ------------------------------------------------------------
   8.  Name look-ups (single rows)
------------------------------------------------------------ */
price_node AS (
    SELECT "OBJECTID","OBJECTNAME"
    FROM YES_ENERGY__SAMPLE_DATA.YES_ENERGY_SAMPLE.DS_OBJECT_LIST_SAMPLE
    WHERE "OBJECTID" = 10000697078
),
load_zone AS (
    SELECT "OBJECTID","OBJECTNAME"
    FROM YES_ENERGY__SAMPLE_DATA.YES_ENERGY_SAMPLE.DS_OBJECT_LIST_SAMPLE
    WHERE "OBJECTID" = 10000712973
)

/* ------------------------------------------------------------
   9.  Final assembly
------------------------------------------------------------ */
SELECT
    'ERCOT'                                                    AS "iso",
    h."DATETIME"                                               AS "datetime",
    'CPT'                                                      AS "timezone",
    CONVERT_TIMEZONE('America/Chicago','UTC',h."DATETIME")     AS "datetime_utc",

    f."ONPEAK",
    f."OFFPEAK",
    f."WEPEAK",
    f."WDPEAK",
    f."MARKETDAY",

    pn."OBJECTNAME"                                            AS "price_node_name",
    pn."OBJECTID"                                              AS "price_node_id",
    pr."DALMP",
    pr."RTLMP",

    lz."OBJECTNAME"                                            AS "load_zone_name",
    lz."OBJECTID"                                              AS "load_zone_id",
    lf."VALUE"                                                 AS "load_forecast",
    lf."PUBLISHDATE"                                           AS "load_forecast_publish_date",
    rl."VALUE"                                                 AS "rtload",

    wf."VALUE"                                                 AS "wind_gen_forecast",
    wf."PUBLISHDATE"                                           AS "wind_gen_forecast_publish_date",
    wg."VALUE"                                                 AS "wind_gen",

    sf."VALUE"                                                 AS "solar_gen_forecast",
    sf."PUBLISHDATE"                                           AS "solar_gen_forecast_publish_date",
    sg."VALUE"                                                 AS "solar_gen",

    (lf."VALUE" - COALESCE(wf."VALUE",0) - COALESCE(sf."VALUE",0))  AS "net_load_forecast",
    (rl."VALUE" - COALESCE(wg."VALUE",0) - COALESCE(sg."VALUE",0))  AS "net_load_real_time"

FROM       hours              h
LEFT JOIN  flags              f   ON f."DATETIME" = h."DATETIME"
LEFT JOIN  prices             pr  ON pr."DATETIME" = h."DATETIME"
LEFT JOIN  load_fc            lf  ON lf."DATETIME" = h."DATETIME"
LEFT JOIN  rt_load            rl  ON rl."DATETIME" = h."DATETIME"
LEFT JOIN  wind_fc            wf  ON wf."DATETIME" = h."DATETIME"
LEFT JOIN  wind_gen           wg  ON wg."DATETIME" = h."DATETIME"
LEFT JOIN  solar_fc           sf  ON sf."DATETIME" = h."DATETIME"
LEFT JOIN  solar_gen          sg  ON sg."DATETIME" = h."DATETIME"
CROSS JOIN price_node         pn          -- single-row look-up
CROSS JOIN load_zone          lz
ORDER BY   h."DATETIME";