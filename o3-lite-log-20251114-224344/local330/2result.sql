WITH
-- 1.  first (landing) page of every session
landing AS (
    SELECT
        al.session,
        al.path
    FROM activity_log AS al
    JOIN (
        SELECT
            session,
            MIN(stamp) AS first_stamp          -- earliest time in the session
        FROM activity_log
        GROUP BY session
    ) AS first
      ON  al.session = first.session
      AND al.stamp   = first.first_stamp
),

-- 2.  last (exit) page of every session
exit AS (
    SELECT
        al.session,
        al.path
    FROM activity_log AS al
    JOIN (
        SELECT
            session,
            MAX(stamp) AS last_stamp           -- latest time in the session
        FROM activity_log
        GROUP BY session
    ) AS last
      ON  al.session = last.session
      AND al.stamp   = last.last_stamp
),

-- 3.  combine landing and exit pages, keeping one record per (session, page)
landing_exit AS (
    SELECT session, path FROM landing
    UNION
    SELECT session, path FROM exit
)

-- 4.  count unique sessions for each page
SELECT
    path,
    COUNT(DISTINCT session) AS session_count
FROM landing_exit
GROUP BY path
ORDER BY session_count DESC, path;