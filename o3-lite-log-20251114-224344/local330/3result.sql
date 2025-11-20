WITH first_last AS (
    /* find the first and last timestamp in every session */
    SELECT
        session,
        MIN(stamp) AS first_stamp,
        MAX(stamp) AS last_stamp
    FROM activity_log
    GROUP BY session
),
landing AS (
    /* pages that are the very first (landing) page in each session */
    SELECT
        al.session,
        al.path
    FROM activity_log AS al
    JOIN first_last AS fl
      ON al.session = fl.session
     AND al.stamp  = fl.first_stamp
    WHERE al.path IS NOT NULL
),
exit AS (
    /* pages that are the very last (exit) page in each session */
    SELECT
        al.session,
        al.path
    FROM activity_log AS al
    JOIN first_last AS fl
      ON al.session = fl.session
     AND al.stamp  = fl.last_stamp
    WHERE al.path IS NOT NULL
),
union_pages AS (
    /* union landing & exit pages; duplicates (same session‐page) removed */
    SELECT session, path FROM landing
    UNION
    SELECT session, path FROM exit
)
SELECT
    path                         AS page,
    COUNT(DISTINCT session)      AS session_count
FROM union_pages
GROUP BY path
ORDER BY session_count DESC, page;