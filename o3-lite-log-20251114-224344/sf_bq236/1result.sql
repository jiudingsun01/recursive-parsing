WITH recent_hail_reports AS (   -- hail events in the last 10 years
    SELECT
        TO_GEOGRAPHY("report_point") AS "hail_geom",
        "timestamp"
    FROM
        NOAA_DATA_PLUS.NOAA_PRELIMINARY_SEVERE_STORMS."HAIL_REPORTS"
    WHERE
        TO_TIMESTAMP_LTZ("timestamp" / 1000000) >= DATEADD(year, -10, CURRENT_TIMESTAMP())   -- past 10 years
),

hail_counts_by_zip AS (         -- spatially join hail events to ZIP-code polygons
    SELECT
        z."zip_code",
        COUNT(*) AS "hail_event_count"
    FROM
        recent_hail_reports  r
    JOIN
        NOAA_DATA_PLUS.GEO_US_BOUNDARIES."ZIP_CODES"  z
      ON ST_WITHIN(r."hail_geom", TO_GEOGRAPHY(z."zip_code_geom"))
    GROUP BY
        z."zip_code"
)

SELECT
    "zip_code",
    "hail_event_count"
FROM
    hail_counts_by_zip
ORDER BY
    "hail_event_count" DESC
LIMIT 5;