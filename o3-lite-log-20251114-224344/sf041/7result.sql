/*=====================================================================
 ERCOT – Daily Market Dynamics Report
 Date: 01-Oct-2022 (local ERCOT time, CDT)
=====================================================================*/
WITH
/*--------------------------------------------------------------------
 1) 24-hour calendar for the report day (guarantees at least 24 rows)
--------------------------------------------------------------------*/
hrs AS (
    SELECT
        DATEADD(hour, seq4(), '2022-10-01'::timestamp) AS "DATETIME"
    FROM TABLE(GENERATOR(ROWCOUNT => 24))
),

/*--------------------------------------------------------------------
 2) Day-ahead / Real-time hourly prices for price-node 10000697078
--------------------------------------------------------------------*/
prices AS (
    SELECT
        "DATETIME",
        "DALMP"::FLOAT  AS dalmp,
        "RTLMP"::FLOAT  AS rtlmp
    FROM YES_ENERGY__SAMPLE_DATA.YES_ENERGY_SAMPLE."DART_PRICES_SAMPLE"
    WHERE "OBJECTID" = 10000697078
      AND DATE("DATETIME") = '2022-10-01'
),

/*--------------------------------------------------------------------
 3) Load forecast (datatypeid = 19060) – keep most-recent publication
--------------------------------------------------------------------*/
load_forecast AS (
    SELECT *
    FROM (
        SELECT
            "DATETIME",
            "VALUE"::FLOAT                              AS load_forecast,
            "PUBLISHDATE"                               AS load_forecast_publish_date,
            ROW_NUMBER() OVER (PARTITION BY "DATETIME"
                               ORDER BY "PUBLISHDATE" DESC) AS rn
        FROM YES_ENERGY__SAMPLE_DATA.YES_ENERGY_SAMPLE."TS_FORECAST_SAMPLE"
        WHERE "OBJECTID"   = 10000712973
          AND "DATATYPEID" = 19060
          AND DATE("DATETIME") = '2022-10-01'
    )
    WHERE rn = 1
),

/*--------------------------------------------------------------------
 4) Actual hourly load from RT_LOADS_SAMPLE
--------------------------------------------------------------------*/
load_actual AS (
    SELECT
        DATE_TRUNC('hour', "DATETIME")                 AS "DATETIME",
        AVG("LOAD"::FLOAT)                             AS actual_load
    FROM YES_ENERGY__SAMPLE_DATA.YES_ENERGY_SAMPLE."RT_LOADS_SAMPLE"
    WHERE "OBJECTID" = 10000712973
      AND DATE("DATETIME") = '2022-10-01'
    GROUP BY 1
),

/*--------------------------------------------------------------------
 5) Wind generation forecast (datatypeid = 9285)
--------------------------------------------------------------------*/
wind_forecast AS (
    SELECT *
    FROM (
        SELECT
            "DATETIME",
            "VALUE"::FLOAT                             AS wind_gen_forecast,
            "PUBLISHDATE"                              AS wind_gen_forecast_publish_date,
            ROW_NUMBER() OVER (PARTITION BY "DATETIME"
                               ORDER BY "PUBLISHDATE" DESC) AS rn
        FROM YES_ENERGY__SAMPLE_DATA.YES_ENERGY_SAMPLE."TS_FORECAST_SAMPLE"
        WHERE "OBJECTID"   = 10000712973
          AND "DATATYPEID" = 9285
          AND DATE("DATETIME") = '2022-10-01'
    )
    WHERE rn = 1
),

/*--------------------------------------------------------------------
 6) Solar generation forecast (datatypeid = 662)
--------------------------------------------------------------------*/
solar_forecast AS (
    SELECT *
    FROM (
        SELECT
            "DATETIME",
            "VALUE"::FLOAT                             AS solar_gen_forecast,
            "PUBLISHDATE"                              AS solar_gen_forecast_publish_date,
            ROW_NUMBER() OVER (PARTITION BY "DATETIME"
                               ORDER BY "PUBLISHDATE" DESC) AS rn
        FROM YES_ENERGY__SAMPLE_DATA.YES_ENERGY_SAMPLE."TS_FORECAST_SAMPLE"
        WHERE "OBJECTID"   = 10000712973
          AND "DATATYPEID" = 662
          AND DATE("DATETIME") = '2022-10-01'
    )
    WHERE rn = 1
),

/*--------------------------------------------------------------------
 7) Actual wind generation (datatypeid = 16) – hourly average
--------------------------------------------------------------------*/
wind_actual AS (
    SELECT
        DATE_TRUNC('hour', "DATETIME")                 AS "DATETIME",
        AVG("VALUE"::FLOAT)                            AS wind_gen
    FROM YES_ENERGY__SAMPLE_DATA.YES_ENERGY_SAMPLE."TS_GEN_SAMPLE"
    WHERE "OBJECTID"   = 10000712973
      AND "DATATYPEID" = 16
      AND DATE("DATETIME") = '2022-10-01'
    GROUP BY 1
),

/*--------------------------------------------------------------------
 8) Actual solar generation (datatypeid = 650) – hourly average
--------------------------------------------------------------------*/
solar_actual AS (
    SELECT
        DATE_TRUNC('hour', "DATETIME")                 AS "DATETIME",
        AVG("VALUE"::FLOAT)                            AS solar_gen
    FROM YES_ENERGY__SAMPLE_DATA.YES_ENERGY_SAMPLE."TS_GEN_SAMPLE"
    WHERE "OBJECTID"   = 10000712973
      AND "DATATYPEID" = 650
      AND DATE("DATETIME") = '2022-10-01'
    GROUP BY 1
),

/*--------------------------------------------------------------------
 9) Descriptive names for price-node & load-zone
--------------------------------------------------------------------*/
price_node AS (
    SELECT
        "PNODENAME"                                   AS price_node_name,
        "OBJECTID"                                    AS price_node_id
    FROM YES_ENERGY__SAMPLE_DATA.YES_ENERGY_SAMPLE."PRICE_NODES_SAMPLE"
    WHERE "OBJECTID" = 10000697078
),
load_zone AS (
    SELECT
        "OBJECTNAME"                                  AS load_zone_name,
        "OBJECTID"                                    AS load_zone_id
    FROM YES_ENERGY__SAMPLE_DATA.YES_ENERGY_SAMPLE."DS_OBJECT_LIST_SAMPLE"
    WHERE "OBJECTID" = 10000712973
)

/*--------------------------------------------------------------------
 10) Final assembly
--------------------------------------------------------------------*/
SELECT
    'ERCOT'                                                     AS iso,
    h."DATETIME"                                                AS datetime,
    'CDT'                                                       AS timezone,
    CONVERT_TIMEZONE('America/Chicago', 'UTC', h."DATETIME")    AS datetime_utc,

    /* Peak / off-peak classifications */
    CASE WHEN EXTRACT(dow FROM h."DATETIME") NOT IN (0,6)
          AND EXTRACT(hour FROM h."DATETIME") BETWEEN 7 AND 21
         THEN 1 ELSE 0 END                                      AS onpeak,
    CASE WHEN EXTRACT(dow FROM h."DATETIME") NOT IN (0,6)
          AND EXTRACT(hour FROM h."DATETIME") BETWEEN 7 AND 21
         THEN 0 ELSE 1 END                                      AS offpeak,
    CASE WHEN EXTRACT(dow FROM h."DATETIME") IN (0,6)
          AND EXTRACT(hour FROM h."DATETIME") BETWEEN 7 AND 21
         THEN 1 ELSE 0 END                                      AS wepeak,
    CASE WHEN EXTRACT(dow FROM h."DATETIME") NOT IN (0,6)
          AND EXTRACT(hour FROM h."DATETIME") BETWEEN 7 AND 21
         THEN 1 ELSE 0 END                                      AS wdpeak,

    pn.price_node_name,
    pn.price_node_id,
    pr.dalmp,
    pr.rtlmp,

    lz.load_zone_name,
    lz.load_zone_id,

    lf.load_forecast,
    lf.load_forecast_publish_date,

    la.actual_load                                            AS rtload,

    wf.wind_gen_forecast,
    wf.wind_gen_forecast_publish_date,
    wa.wind_gen,

    sf.solar_gen_forecast,
    sf.solar_gen_forecast_publish_date,
    sa.solar_gen,

    /* Net-load calculations */
    (lf.load_forecast
       - COALESCE(wf.wind_gen_forecast, 0)
       - COALESCE(sf.solar_gen_forecast, 0))                  AS net_load_forecast,

    (la.actual_load
       - COALESCE(wa.wind_gen, 0)
       - COALESCE(sa.solar_gen, 0))                           AS net_load_real_time

FROM hrs                             h
LEFT JOIN prices          pr  ON pr."DATETIME" = h."DATETIME"
LEFT JOIN price_node      pn  ON TRUE
LEFT JOIN load_zone       lz  ON TRUE
LEFT JOIN load_forecast   lf  ON lf."DATETIME" = h."DATETIME"
LEFT JOIN load_actual     la  ON la."DATETIME" = h."DATETIME"
LEFT JOIN wind_forecast   wf  ON wf."DATETIME" = h."DATETIME"
LEFT JOIN solar_forecast  sf  ON sf."DATETIME" = h."DATETIME"
LEFT JOIN wind_actual     wa  ON wa."DATETIME" = h."DATETIME"
LEFT JOIN solar_actual    sa  ON sa."DATETIME" = h."DATETIME"
ORDER BY h."DATETIME";