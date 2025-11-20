/*--------------------------------------------------------------------
 ERCOT  –  Daily Market-Dynamics Report
 Target Day : 2022-10-01   (CPT / “America/Chicago”)
--------------------------------------------------------------------*/
WITH hrs AS (   /* build canonical 24-hour timeline for the day */
    SELECT 
        DATEADD(hour, SEQ4(), TO_TIMESTAMP_NTZ('2022-10-01 00:00:00')) AS "DATETIME"
    FROM TABLE(GENERATOR(ROWCOUNT => 24))
),

hour_dim AS (   /* add time-zone & peak/off-peak flags */
    SELECT
        h."DATETIME",
        CONVERT_TIMEZONE('America/Chicago','UTC', h."DATETIME")                AS "DATETIME_UTC",
        'CDT'                                                                  AS "TIMEZONE",
        CASE WHEN DATE_PART('DOW', h."DATETIME") BETWEEN 1 AND 5           /* Mon-Fri */
                  AND DATE_PART('HOUR', h."DATETIME") BETWEEN 6 AND 21
             THEN 1 ELSE 0 END                                                 AS "WDPEAK",
        CASE WHEN DATE_PART('DOW', h."DATETIME") IN (0,6)                  /* Sun/Sat */
                  AND DATE_PART('HOUR', h."DATETIME") BETWEEN 6 AND 21
             THEN 1 ELSE 0 END                                                 AS "WEPEAK",
        /* overall on/off-peak */
        CASE WHEN DATE_PART('HOUR', h."DATETIME") BETWEEN 6 AND 21
             THEN 1 ELSE 0 END                                                 AS "ONPEAK",
        CASE WHEN DATE_PART('HOUR', h."DATETIME") NOT BETWEEN 6 AND 21
             THEN 1 ELSE 0 END                                                 AS "OFFPEAK",
        TO_DATE(h."DATETIME")                                                  AS "MARKETDAY"
    FROM hrs h
),

prices AS (      /* Day-Ahead & Real-Time LMPs – hourly granularity */
    SELECT
        DATE_TRUNC('HOUR', "DATETIME")                        AS "DATETIME",
        MAX(TO_DOUBLE("DALMP"))                               AS "DALMP",
        MAX(TO_DOUBLE("RTLMP"))                               AS "RTLMP"
    FROM YES_ENERGY__SAMPLE_DATA.YES_ENERGY_SAMPLE.DART_PRICES_SAMPLE
    WHERE "OBJECTID" = 10000697078
      AND CAST("DATETIME" AS DATE) = '2022-10-01'
    GROUP BY 1
),

load_fc AS (     /* most-recent load forecast (datatype 19060) */
    SELECT "DATETIME",
           TO_DOUBLE("VALUE")     AS "LOAD_FORECAST",
           "PUBLISHDATE"          AS "LOAD_FC_PUBLISHDATE"
    FROM (
        SELECT tf.*,
               ROW_NUMBER() OVER (PARTITION BY tf."DATETIME"
                                  ORDER BY tf."PUBLISHDATE" DESC) AS rn
        FROM YES_ENERGY__SAMPLE_DATA.YES_ENERGY_SAMPLE.TS_FORECAST_SAMPLE tf
        WHERE tf."OBJECTID"   = 10000712973
          AND tf."DATATYPEID" = 19060
          AND CAST(tf."DATETIME" AS DATE) = '2022-10-01'
    )
    WHERE rn = 1
),

rt_load AS (     /* aggregate 5-min RT load to hourly MW */
    SELECT DATE_TRUNC('HOUR', "DATETIME")              AS "DATETIME",
           AVG(TO_DOUBLE("LOAD"))                      AS "RTLOAD"
    FROM YES_ENERGY__SAMPLE_DATA.YES_ENERGY_SAMPLE.RT_LOADS_SAMPLE
    WHERE "OBJECTID" = 10000712973
      AND CAST("DATETIME" AS DATE) = '2022-10-01'
    GROUP BY 1
),

wind_fc AS (     /* latest wind forecast (datatype 9285) */
    SELECT "DATETIME",
           TO_DOUBLE("VALUE")     AS "WIND_GEN_FORECAST",
           "PUBLISHDATE"          AS "WIND_FC_PUBLISHDATE"
    FROM (
        SELECT tf.*,
               ROW_NUMBER() OVER (PARTITION BY tf."DATETIME"
                                  ORDER BY tf."PUBLISHDATE" DESC) AS rn
        FROM YES_ENERGY__SAMPLE_DATA.YES_ENERGY_SAMPLE.TS_FORECAST_SAMPLE tf
        WHERE tf."OBJECTID"   = 10000712973
          AND tf."DATATYPEID" = 9285
          AND CAST(tf."DATETIME" AS DATE) = '2022-10-01'
    )
    WHERE rn = 1
),

solar_fc AS (    /* latest solar forecast (datatype 662) */
    SELECT "DATETIME",
           TO_DOUBLE("VALUE")     AS "SOLAR_GEN_FORECAST",
           "PUBLISHDATE"          AS "SOLAR_FC_PUBLISHDATE"
    FROM (
        SELECT tf.*,
               ROW_NUMBER() OVER (PARTITION BY tf."DATETIME"
                                  ORDER BY tf."PUBLISHDATE" DESC) AS rn
        FROM YES_ENERGY__SAMPLE_DATA.YES_ENERGY_SAMPLE.TS_FORECAST_SAMPLE tf
        WHERE tf."OBJECTID"   = 10000712973
          AND tf."DATATYPEID" = 662
          AND CAST(tf."DATETIME" AS DATE) = '2022-10-01'
    )
    WHERE rn = 1
),

wind_rt AS (     /* actual wind gen (datatype 16) */
    SELECT DATE_TRUNC('HOUR', "DATETIME")        AS "DATETIME",
           AVG(TO_DOUBLE("VALUE"))               AS "WIND_GEN"
    FROM YES_ENERGY__SAMPLE_DATA.YES_ENERGY_SAMPLE.TS_GEN_SAMPLE
    WHERE "OBJECTID"   = 10000712973
      AND "DATATYPEID" = 16
      AND CAST("DATETIME" AS DATE) = '2022-10-01'
    GROUP BY 1
),

solar_rt AS (    /* actual solar gen (datatype 650) */
    SELECT DATE_TRUNC('HOUR', "DATETIME")        AS "DATETIME",
           AVG(TO_DOUBLE("VALUE"))               AS "SOLAR_GEN"
    FROM YES_ENERGY__SAMPLE_DATA.YES_ENERGY_SAMPLE.TS_GEN_SAMPLE
    WHERE "OBJECTID"   = 10000712973
      AND "DATATYPEID" = 650
      AND CAST("DATETIME" AS DATE) = '2022-10-01'
    GROUP BY 1
)

SELECT
    'ERCOT'                                   AS "ISO",
    hd."DATETIME",
    hd."TIMEZONE",
    hd."DATETIME_UTC",
    hd."ONPEAK",
    hd."OFFPEAK",
    hd."WEPEAK",
    hd."WDPEAK",
    hd."MARKETDAY",
    'HB_NORTH'                                AS "PRICE_NODE_NAME",
    10000697078                               AS "PRICE_NODE_ID",
    pr."DALMP",
    pr."RTLMP",
    'ERCOT_SYSTEM'                            AS "LOAD_ZONE_NAME",
    10000712973                               AS "LOAD_ZONE_ID",
    lf."LOAD_FORECAST",
    lf."LOAD_FC_PUBLISHDATE"                  AS "LOAD_FORECAST_PUBLISH_DATE",
    rl."RTLOAD",
    wf."WIND_GEN_FORECAST",
    wf."WIND_FC_PUBLISHDATE"                  AS "WIND_GEN_FORECAST_PUBLISH_DATE",
    wr."WIND_GEN",
    sf."SOLAR_GEN_FORECAST",
    sf."SOLAR_FC_PUBLISHDATE"                 AS "SOLAR_GEN_FORECAST_PUBLISH_DATE",
    sr."SOLAR_GEN",
    (lf."LOAD_FORECAST"
         - COALESCE(wf."WIND_GEN_FORECAST",0)
         - COALESCE(sf."SOLAR_GEN_FORECAST",0)) AS "NET_LOAD_FORECAST",
    (rl."RTLOAD"
         - COALESCE(wr."WIND_GEN",0)
         - COALESCE(sr."SOLAR_GEN",0))          AS "NET_LOAD_REAL_TIME"
FROM hour_dim  hd
LEFT JOIN prices     pr ON pr."DATETIME" = hd."DATETIME"
LEFT JOIN load_fc    lf ON lf."DATETIME" = hd."DATETIME"
LEFT JOIN rt_load    rl ON rl."DATETIME" = hd."DATETIME"
LEFT JOIN wind_fc    wf ON wf."DATETIME" = hd."DATETIME"
LEFT JOIN solar_fc   sf ON sf."DATETIME" = hd."DATETIME"
LEFT JOIN wind_rt    wr ON wr."DATETIME" = hd."DATETIME"
LEFT JOIN solar_rt   sr ON sr."DATETIME" = hd."DATETIME"
ORDER BY hd."DATETIME";