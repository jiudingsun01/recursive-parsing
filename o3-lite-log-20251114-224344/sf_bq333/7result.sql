WITH "sessions" AS (
    SELECT 
        "browser",
        "session_id",
        (MAX("created_at") - MIN("created_at")) / 1000000.0 AS "session_duration_sec"
    FROM THELOOK_ECOMMERCE.THELOOK_ECOMMERCE.EVENTS
    GROUP BY 
        "browser",
        "session_id"
),
"browser_stats" AS (
    SELECT
        "browser",
        AVG("session_duration_sec") AS "avg_session_duration_sec",
        COUNT(*) AS "total_sessions"
    FROM "sessions"
    GROUP BY 
        "browser"
    HAVING 
        COUNT(*) > 10          -- only include browsers with more than 10 total sessions
)
SELECT
    "browser",
    ROUND("avg_session_duration_sec", 4) AS "avg_session_duration_sec"
FROM "browser_stats"
ORDER BY 
    "avg_session_duration_sec" ASC
LIMIT 3;