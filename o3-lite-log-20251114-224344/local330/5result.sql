WITH ranked AS (
    SELECT
        session,
        path,
        stamp,
        RANK() OVER (PARTITION BY session ORDER BY stamp)       AS rn_first,
        RANK() OVER (PARTITION BY session ORDER BY stamp DESC)  AS rn_last
    FROM activity_log
    WHERE path IS NOT NULL
),
landing AS (
    SELECT DISTINCT session, path
    FROM ranked
    WHERE rn_first = 1
),
exit AS (
    SELECT DISTINCT session, path
    FROM ranked
    WHERE rn_last = 1
),
landing_exit_union AS (
    SELECT * FROM landing
    UNION
    SELECT * FROM exit
)
SELECT
    path,
    COUNT(DISTINCT session) AS session_count
FROM landing_exit_union
GROUP BY path
ORDER BY session_count DESC, path;