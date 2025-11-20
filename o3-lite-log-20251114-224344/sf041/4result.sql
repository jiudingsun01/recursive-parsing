/* ======================================================================
   ERCOT – Hourly Market-Dynamics Report   (1-Oct-2022, Central Time)
   ====================================================================== */
WITH hours AS (   /* build 24 hourly time stamps for the study day */
    SELECT
        DATEADD(hour, seq4(), '2022-10-01'::timestamp_ntz) AS hour_start
    FROM TABLE(GENERATOR(ROWCOUNT => 24))
),

peak_flags AS (   /* derive peak/off-peak classifications */
    SELECT
        h.hour_start                                               AS HOUR_START,
        'CDT'                                                      AS TIMEZONE,   /* 1-Oct-2022 is during CDT */
        CASE WHEN DAYOFWEEK(h.hour_start) BETWEEN 2 AND 6          -- Mon–Fri
                  AND DATE_PART(hour , h.hour_start) BETWEEN 7 AND 21
             THEN 1 ELSE 0 END                                     AS ONPEAK,
        CASE WHEN NOT (DAYOFWEEK(h.hour_start) BETWEEN 2 AND 6
                       AND DATE_PART(hour , h.hour_start) BETWEEN 7 AND 21)
             THEN 1 ELSE 0 END                                     AS OFFPEAK,
        CASE WHEN DAYOFWEEK(h.hour_start) IN (1,7)                 -- Sat/Sun
                  AND DATE_PART(hour , h.hour_start) BETWEEN 7 AND 21
             THEN 1 ELSE 0 END                                     AS WEPEAK,
        CASE WHEN DAYOFWEEK(h.hour_start) BETWEEN 2 AND 6
                  AND DATE_PART(hour , h.hour_start) BETWEEN 7 AND 21
             THEN 1 ELSE 0 END                                     AS WDPEAK
    FROM hours h
),

price_data AS (   /* Day-ahead & Real-time prices for price node 10000697078 */
    SELECT
        "DATETIME"                               AS HOUR_START,
        "DALMP" ::FLOAT                          AS DALMP,
        "RTLMP" ::FLOAT                          AS RTLMP
    FROM "YES_ENERGY__SAMPLE_DATA"."YES_ENERGY_SAMPLE"."DART_PRICES_SAMPLE"
    WHERE "OBJECTID" = 10000697078
      AND DATE_TRUNC('day', "DATETIME") = '2022-10-01'
      AND "RTFINAL" = 'Y'
),

load_forecast AS (  /* Load forecast – datatypeid 19060, most-recent vintage */
    SELECT
        HOUR_START,
        VALUE      ::FLOAT      AS LOAD_FORECAST,
        PUBLISHDATE             AS LOAD_FORECAST_PUBLISH_DATE
    FROM (
        SELECT
            DATE_TRUNC('hour', "DATETIME")                         AS HOUR_START,
            "VALUE",
            "PUBLISHDATE",
            ROW_NUMBER() OVER (PARTITION BY DATE_TRUNC('hour',"DATETIME")
                               ORDER BY "PUBLISHDATE" DESC)        AS RN
        FROM "YES_ENERGY__SAMPLE_DATA"."YES_ENERGY_SAMPLE"."TS_FORECAST_SAMPLE"
        WHERE "OBJECTID"   = 10000712973
          AND "DATATYPEID" = 19060
          AND DATE_TRUNC('day', "DATETIME") = '2022-10-01'
    )
    WHERE RN = 1
),

load_actual AS (   /* Real-time load */
    SELECT
        "DATETIME"                    AS HOUR_START,
        "RTLOAD" ::FLOAT              AS RTLOAD
    FROM "YES_ENERGY__SAMPLE_DATA"."YES_ENERGY_SAMPLE"."DART_LOADS_SAMPLE"
    WHERE "OBJECTID" = 10000712973
      AND DATE_TRUNC('day', "DATETIME") = '2022-10-01'
      AND "RTFINAL" = 'Y'
),

wind_fcst AS (     /* Wind generation forecast – datatypeid 9285 */
    SELECT
        HOUR_START,
        VALUE      ::FLOAT     AS WIND_GEN_FORECAST,
        PUBLISHDATE            AS WIND_GEN_FORECAST_PUBLISH_DATE
    FROM (
        SELECT
            DATE_TRUNC('hour', "DATETIME")                        AS HOUR_START,
            "VALUE",
            "PUBLISHDATE",
            ROW_NUMBER() OVER (PARTITION BY DATE_TRUNC('hour',"DATETIME")
                               ORDER BY "PUBLISHDATE" DESC)       AS RN
        FROM "YES_ENERGY__SAMPLE_DATA"."YES_ENERGY_SAMPLE"."TS_FORECAST_SAMPLE"
        WHERE "OBJECTID"   = 10000712973
          AND "DATATYPEID" = 9285
          AND DATE_TRUNC('day', "DATETIME") = '2022-10-01'
    )
    WHERE RN = 1
),

solar_fcst AS (    /* Solar generation forecast – datatypeid 662 */
    SELECT
        HOUR_START,
        VALUE      ::FLOAT     AS SOLAR_GEN_FORECAST,
        PUBLISHDATE            AS SOLAR_GEN_FORECAST_PUBLISH_DATE
    FROM (
        SELECT
            DATE_TRUNC('hour', "DATETIME")                        AS HOUR_START,
            "VALUE",
            "PUBLISHDATE",
            ROW_NUMBER() OVER (PARTITION BY DATE_TRUNC('hour',"DATETIME")
                               ORDER BY "PUBLISHDATE" DESC)       AS RN
        FROM "YES_ENERGY__SAMPLE_DATA"."YES_ENERGY_SAMPLE"."TS_FORECAST_SAMPLE"
        WHERE "OBJECTID"   = 10000712973
          AND "DATATYPEID" = 662
          AND DATE_TRUNC('day', "DATETIME") = '2022-10-01'
    )
    WHERE RN = 1
),

wind_actual AS (   /* Actual wind generation – datatypeid 16 */
    SELECT
        DATE_TRUNC('hour', "DATETIME")     AS HOUR_START,
        AVG("VALUE"::FLOAT)                AS WIND_GEN
    FROM "YES_ENERGY__SAMPLE_DATA"."YES_ENERGY_SAMPLE"."TS_GEN_SAMPLE"
    WHERE "OBJECTID"   = 10000712973
      AND "DATATYPEID" = 16
      AND DATE_TRUNC('day', "DATETIME") = '2022-10-01'
    GROUP BY DATE_TRUNC('hour', "DATETIME")
),

solar_actual AS (  /* Actual solar generation – datatypeid 650 */
    SELECT
        DATE_TRUNC('hour', "DATETIME")     AS HOUR_START,
        AVG("VALUE"::FLOAT)                AS SOLAR_GEN
    FROM "YES_ENERGY__SAMPLE_DATA"."YES_ENERGY_SAMPLE"."TS_GEN_SAMPLE"
    WHERE "OBJECTID"   = 10000712973
      AND "DATATYPEID" = 650
      AND DATE_TRUNC('day', "DATETIME") = '2022-10-01'
    GROUP BY DATE_TRUNC('hour', "DATETIME")
)

/* ========================== FINAL REPORT ===============================*/
SELECT
    pf.HOUR_START,
    pf.TIMEZONE,
    pf.ONPEAK,
    pf.OFFPEAK,
    pf.WEPEAK,
    pf.WDPEAK,

    ROUND(p.DALMP,  4)                             AS DALMP,
    ROUND(p.RTLMP,  4)                             AS RTLMP,

    ROUND(lf.LOAD_FORECAST, 4)                     AS LOAD_FORECAST,
    lf.LOAD_FORECAST_PUBLISH_DATE,

    ROUND(la.RTLOAD, 4)                            AS RTLOAD,

    ROUND(wf.WIND_GEN_FORECAST, 4)                 AS WIND_GEN_FORECAST,
    wf.WIND_GEN_FORECAST_PUBLISH_DATE,
    ROUND(wa.WIND_GEN, 4)                          AS WIND_GEN,

    ROUND(sf.SOLAR_GEN_FORECAST, 4)                AS SOLAR_GEN_FORECAST,
    sf.SOLAR_GEN_FORECAST_PUBLISH_DATE,
    ROUND(sa.SOLAR_GEN, 4)                         AS SOLAR_GEN,

    ROUND(
        COALESCE(lf.LOAD_FORECAST,0)
      - COALESCE(wf.WIND_GEN_FORECAST,0)
      - COALESCE(sf.SOLAR_GEN_FORECAST,0), 4)      AS NET_LOAD_FORECAST,

    ROUND(
        COALESCE(la.RTLOAD,0)
      - COALESCE(wa.WIND_GEN,0)
      - COALESCE(sa.SOLAR_GEN,0), 4)               AS NET_LOAD_REAL_TIME

FROM peak_flags pf
LEFT JOIN price_data    p  ON pf.HOUR_START = p.HOUR_START
LEFT JOIN load_forecast lf ON pf.HOUR_START = lf.HOUR_START
LEFT JOIN load_actual   la ON pf.HOUR_START = la.HOUR_START
LEFT JOIN wind_fcst     wf ON pf.HOUR_START = wf.HOUR_START
LEFT JOIN solar_fcst    sf ON pf.HOUR_START = sf.HOUR_START
LEFT JOIN wind_actual   wa ON pf.HOUR_START = wa.HOUR_START
LEFT JOIN solar_actual  sa ON pf.HOUR_START = sa.HOUR_START

ORDER BY pf.HOUR_START;