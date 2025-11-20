WITH session_durations AS (
    /* Calculate duration (in seconds) for every session */
    SELECT
        "browser",
        "session_id",
        (MAX("created_at") - MIN("created_at")) / 1000000.0 AS session_duration_seconds
    FROM THELOOK_ECOMMERCE.THELOOK_ECOMMERCE.EVENTS
    GROUP BY "browser", "session_id"
),
browser_averages AS (
    /* Average session duration per browser, keeping only browsers with > 10 sessions */
    SELECT
        "browser",
        COUNT(*) AS total_sessions,
        AVG(session_duration_seconds) AS avg_session_duration_seconds
    FROM session_durations
    GROUP BY "browser"
    HAVING COUNT(*) > 10
)
SELECT
    "browser",
    ROUND(avg_session_duration_seconds, 4) AS avg_session_duration_seconds
FROM browser_averages
ORDER BY avg_session_duration_seconds ASC
LIMIT 3;