/*------------------------------------------------------------
ERCOT Daily Market Dynamics Report  –  01-Oct-2022
--------------------------------------------------------------*/
WITH base_hours AS (      /* 24-hour clock (local ERCOT time) */
    SELECT
        DATEADD('hour', seq4(), TO_TIMESTAMP_NTZ('2022-10-01 00:00:00'))  AS "DATETIME_LOCAL"
    FROM TABLE(GENERATOR(ROWCOUNT => 24))
), clock AS (             /* classify peak buckets & add UTC */
    SELECT
        bh."DATETIME_LOCAL"                                        AS "DATETIME",
        CONVERT_TIMEZONE('America/Chicago', 'UTC', bh."DATETIME_LOCAL") AS "DATETIME_UTC",
        CASE WHEN EXTRACT(HOUR FROM bh."DATETIME_LOCAL") BETWEEN 7 AND 21
                  AND EXTRACT(DOW  FROM bh."DATETIME_LOCAL") BETWEEN 1 AND 5
             THEN 1 ELSE 0 END                                     AS "ONPEAK",
        CASE WHEN EXTRACT(HOUR FROM bh."DATETIME_LOCAL") NOT BETWEEN 7 AND 21
             THEN 1 ELSE 0 END                                     AS "OFFPEAK",
        CASE WHEN EXTRACT(DOW FROM bh."DATETIME_LOCAL") IN (0,6)     /* Sun=0, Sat=6 */
                  AND EXTRACT(HOUR FROM bh."DATETIME_LOCAL") BETWEEN 7 AND 21
             THEN 1 ELSE 0 END                                     AS "WEPEAK",
        CASE WHEN EXTRACT(DOW FROM bh."DATETIME_LOCAL") BETWEEN 1 AND 5
                  AND EXTRACT(HOUR FROM bh."DATETIME_LOCAL") BETWEEN 7 AND 21
             THEN 1 ELSE 0 END                                     AS "WDPEAK",
        DATE_TRUNC('day', bh."DATETIME_LOCAL")                      AS "MARKETDAY",
        'CDT'                                                       AS "TIMEZONE"
    FROM base_hours bh
),
price_node AS (           /* node meta */
    SELECT "OBJECTID", "PNODENAME"
    FROM YES_ENERGY__SAMPLE_DATA.YES_ENERGY_SAMPLE."PRICE_NODES_SAMPLE"
    WHERE "OBJECTID" = 10000697078
),
prices AS (               /* DA & RT prices (final) */
    SELECT
        "DATETIME",
        "DALMP",
        "RTLMP"
    FROM YES_ENERGY__SAMPLE_DATA.YES_ENERGY_SAMPLE."DART_PRICES_SAMPLE"
    WHERE "OBJECTID" = 10000697078
      AND "RTFINAL"  = 'Y'
      AND CAST("DATETIME" AS DATE) = '2022-10-01'
),
latest_forecast AS (      /* helper to pick latest-published FCST values */
    SELECT
        f."DATETIME",
        f."DATATYPEID",
        f."VALUE",
        ROW_NUMBER() OVER (PARTITION BY f."DATETIME", f."DATATYPEID"
                           ORDER BY f."PUBLISHDATE" DESC) AS rn
    FROM YES_ENERGY__SAMPLE_DATA.YES_ENERGY_SAMPLE."TS_FORECAST_SAMPLE" f
    WHERE f."OBJECTID" = 10000712973
      AND f."DATATYPEID" IN (19060, 9285, 662)     -- load, wind, solar forecasts
      AND CAST(f."DATETIME" AS DATE) = '2022-10-01'
),
load_fcst  AS (SELECT "DATETIME","VALUE" AS "LOAD_FORECAST"
               FROM latest_forecast WHERE rn=1 AND "DATATYPEID"=19060),
wind_fcst  AS (SELECT "DATETIME","VALUE" AS "WIND_GEN_FORECAST"
               FROM latest_forecast WHERE rn=1 AND "DATATYPEID"=9285),
solar_fcst AS (SELECT "DATETIME","VALUE" AS "SOLAR_GEN_FORECAST"
               FROM latest_forecast WHERE rn=1 AND "DATATYPEID"=662),
load_rt  AS (SELECT "DATETIME","VALUE" AS "RTLOAD"
             FROM YES_ENERGY__SAMPLE_DATA.YES_ENERGY_SAMPLE."TS_LOAD_SAMPLE"
             WHERE "OBJECTID"=10000712973
               AND CAST("DATETIME" AS DATE)='2022-10-01'),
wind_rt  AS (SELECT "DATETIME","VALUE" AS "WIND_GEN"
             FROM YES_ENERGY__SAMPLE_DATA.YES_ENERGY_SAMPLE."TS_GEN_SAMPLE"
             WHERE "OBJECTID"=10000712973 AND "DATATYPEID"=16
               AND CAST("DATETIME" AS DATE)='2022-10-01'),
solar_rt AS (SELECT "DATETIME","VALUE" AS "SOLAR_GEN"
             FROM YES_ENERGY__SAMPLE_DATA.YES_ENERGY_SAMPLE."TS_GEN_SAMPLE"
             WHERE "OBJECTID"=10000712973 AND "DATATYPEID"=650
               AND CAST("DATETIME" AS DATE)='2022-10-01'),
load_zone AS (
    SELECT "OBJECTID","OBJECTNAME"
    FROM YES_ENERGY__SAMPLE_DATA.YES_ENERGY_SAMPLE."DS_OBJECT_LIST_SAMPLE"
    WHERE "OBJECTID"=10000712973
)
SELECT
    'ERCOT'                                    AS "iso",
    c."DATETIME"                               AS "datetime",
    c."TIMEZONE"                               AS "timezone",
    c."DATETIME_UTC"                           AS "datetime_utc",
    c."ONPEAK", c."OFFPEAK", c."WEPEAK", c."WDPEAK",
    c."MARKETDAY"                              AS "marketday",
    pn."PNODENAME"                             AS "price_node_name",
    pn."OBJECTID"                              AS "price_node_id",
    pr."DALMP", pr."RTLMP",
    lz."OBJECTNAME"                            AS "load_zone_name",
    lz."OBJECTID"                              AS "load_zone_id",
    lf."LOAD_FORECAST",
    lr."RTLOAD",
    wf."WIND_GEN_FORECAST",
    wr."WIND_GEN",
    sf."SOLAR_GEN_FORECAST",
    sr."SOLAR_GEN",
    (lf."LOAD_FORECAST"
        - COALESCE(wf."WIND_GEN_FORECAST",0)
        - COALESCE(sf."SOLAR_GEN_FORECAST",0)) AS "net_load_forecast",
    (lr."RTLOAD"
        - COALESCE(wr."WIND_GEN",0)
        - COALESCE(sr."SOLAR_GEN",0))          AS "net_load_real_time"
FROM       clock            c
CROSS JOIN price_node       pn
CROSS JOIN load_zone        lz
LEFT JOIN prices            pr  ON c."DATETIME" = pr."DATETIME"
LEFT JOIN load_fcst         lf  ON c."DATETIME" = lf."DATETIME"
LEFT JOIN load_rt           lr  ON c."DATETIME" = lr."DATETIME"
LEFT JOIN wind_fcst         wf  ON c."DATETIME" = wf."DATETIME"
LEFT JOIN wind_rt           wr  ON c."DATETIME" = wr."DATETIME"
LEFT JOIN solar_fcst        sf  ON c."DATETIME" = sf."DATETIME"
LEFT JOIN solar_rt          sr  ON c."DATETIME" = sr."DATETIME"
ORDER BY c."DATETIME";