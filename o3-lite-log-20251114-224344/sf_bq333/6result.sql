WITH sessions AS (
    -- Calculate the duration (in seconds) of each individual session
    SELECT
        "browser",
        "session_id",
        (MAX("created_at") - MIN("created_at")) / 1000000.0 AS "session_duration_sec"
    FROM THELOOK_ECOMMERCE.THELOOK_ECOMMERCE."EVENTS"
    GROUP BY
        "browser",
        "session_id"
),
browser_avg AS (
    -- Compute the average session duration and total session count per browser
    SELECT
        "browser",
        AVG("session_duration_sec") AS "avg_session_duration_sec",
        COUNT(*)                  AS "total_sessions"
    FROM sessions
    GROUP BY
        "browser"
    HAVING
        COUNT(*) > 10             -- include only browsers with more than 10 sessions
)
-- Return the three browsers with the shortest average session durations
SELECT
    "browser",
    ROUND("avg_session_duration_sec", 4) AS "average_session_duration_seconds"
FROM browser_avg
ORDER BY
    "avg_session_duration_sec" ASC
LIMIT 3;