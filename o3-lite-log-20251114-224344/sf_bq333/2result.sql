WITH session_durations AS (
    SELECT
        "browser",
        "session_id",
        (MAX("created_at") - MIN("created_at")) / 1000000.0 AS session_duration_seconds
    FROM THELOOK_ECOMMERCE.THELOOK_ECOMMERCE."EVENTS"
    GROUP BY
        "browser",
        "session_id"
),
browser_averages AS (
    SELECT
        "browser",
        AVG(session_duration_seconds) AS avg_session_duration_seconds,
        COUNT(*) AS total_sessions
    FROM session_durations
    GROUP BY
        "browser"
    HAVING COUNT(*) > 10          -- only include browsers with more than 10 sessions
)
SELECT
    "browser",
    ROUND(avg_session_duration_seconds, 4) AS average_session_duration_seconds
FROM browser_averages
ORDER BY
    average_session_duration_seconds ASC
LIMIT 3;