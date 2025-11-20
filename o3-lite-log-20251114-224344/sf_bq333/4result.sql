WITH session_bounds AS (
    /* Find the first and last event times (in micro-seconds) for every session */
    SELECT
        "session_id",
        "browser",
        MIN("created_at") AS first_ts,
        MAX("created_at") AS last_ts
    FROM THELOOK_ECOMMERCE.THELOOK_ECOMMERCE."EVENTS"
    GROUP BY
        "session_id",
        "browser"
), session_durations AS (
    /* Convert each session’s duration to seconds */
    SELECT
        "browser",
        (last_ts - first_ts) / 1000000.0 AS session_seconds
    FROM session_bounds
), browser_avgs AS (
    /* Compute average session duration per browser and keep only those with >10 sessions */
    SELECT
        "browser",
        AVG(session_seconds) AS avg_session_seconds,
        COUNT(*)            AS session_count
    FROM session_durations
    GROUP BY
        "browser"
    HAVING COUNT(*) > 10
)
SELECT
    "browser",
    ROUND(avg_session_seconds, 4) AS "average_session_duration_seconds"
FROM browser_avgs
ORDER BY
    avg_session_seconds ASC      -- shortest first
LIMIT 3;