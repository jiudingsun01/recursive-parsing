WITH session_range AS (
    -- first and last timestamps for every session
    SELECT
        session,
        MIN(stamp) AS first_stamp,
        MAX(stamp) AS last_stamp
    FROM activity_log
    GROUP BY session
),
landing_pages AS (
    -- pages that are the first page in their session
    SELECT DISTINCT
        al.session,
        al.path
    FROM activity_log AS al
    JOIN session_range AS sr
      ON al.session = sr.session
     AND al.stamp  = sr.first_stamp
),
exit_pages AS (
    -- pages that are the last page in their session
    SELECT DISTINCT
        al.session,
        al.path
    FROM activity_log AS al
    JOIN session_range AS sr
      ON al.session = sr.session
     AND al.stamp  = sr.last_stamp
),
landing_or_exit AS (
    -- union so each (session, page) appears only once
    SELECT * FROM landing_pages
    UNION
    SELECT * FROM exit_pages
)
SELECT
    path,
    COUNT(DISTINCT session) AS unique_sessions
FROM landing_or_exit
GROUP BY path
ORDER BY unique_sessions DESC, path;