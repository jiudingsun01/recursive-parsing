WITH session_durations AS (
    /* Calculate duration (in seconds) of every individual session */
    SELECT
        "session_id",
        "browser",
        (MAX("created_at") - MIN("created_at")) / 1000000.0 AS session_duration_sec   -- micro- to seconds
    FROM THELOOK_ECOMMERCE.THELOOK_ECOMMERCE."EVENTS"
    GROUP BY "session_id", "browser"
),
browser_averages AS (
    /* Compute average session duration per browser, keeping only browsers with >10 sessions */
    SELECT
        "browser",
        AVG(session_duration_sec) AS avg_session_duration_sec,
        COUNT(*)                AS total_sessions
    FROM session_durations
    GROUP BY "browser"
    HAVING COUNT(*) > 10
)
SELECT
    "browser",
    ROUND(avg_session_duration_sec, 4) AS avg_session_duration_sec
FROM browser_averages
ORDER BY avg_session_duration_sec ASC
LIMIT 3;