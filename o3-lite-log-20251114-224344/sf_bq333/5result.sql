WITH session_durations AS (
    /* 1.  Duration (in seconds) for every unique session */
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
    /* 2.  Average duration and session counts per browser */
    SELECT
        "browser",
        AVG(session_duration_seconds)     AS avg_session_duration_seconds,
        COUNT(*)                          AS session_count
    FROM session_durations
    GROUP BY
        "browser"
    HAVING COUNT(*) > 10                 -- only browsers with >10 sessions
)
SELECT
    "browser",
    ROUND(avg_session_duration_seconds, 4) AS "average_session_duration_seconds"
FROM
    browser_averages
ORDER BY
    avg_session_duration_seconds ASC      -- shortest first
LIMIT 3;