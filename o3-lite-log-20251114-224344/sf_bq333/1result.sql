WITH session_durations AS (
    /* 1.  Calculate duration (in seconds) for every individual session */
    SELECT
        "browser",
        "session_id",
        (MAX("created_at") - MIN("created_at")) / 1e6 AS session_duration_sec   -- timestamps are in micro-seconds
    FROM THELOOK_ECOMMERCE.THELOOK_ECOMMERCE.EVENTS
    GROUP BY
        "browser",
        "session_id"
),
browser_stats AS (
    /* 2.  Compute average session duration per browser
           and keep only browsers with more than 10 sessions */
    SELECT
        "browser",
        AVG(session_duration_sec) AS avg_session_duration_sec,
        COUNT(*)                  AS session_count
    FROM session_durations
    GROUP BY
        "browser"
    HAVING COUNT(*) > 10
)
/* 3.  Return the 3 browsers with the shortest average session duration */
SELECT
    "browser",
    ROUND(avg_session_duration_sec, 4) AS average_session_duration_seconds
FROM browser_stats
ORDER BY
    avg_session_duration_sec ASC
LIMIT 3;