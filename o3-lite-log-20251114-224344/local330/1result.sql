WITH landing AS (
    /* first (landing) page in each session */
    SELECT a.session,
           a.path
    FROM   activity_log AS a
    JOIN   (
              SELECT session, MIN(stamp) AS first_stamp
              FROM   activity_log
              GROUP  BY session
           ) AS f
           ON  a.session = f.session
           AND a.stamp   = f.first_stamp
),
exit AS (
    /* last (exit) page in each session */
    SELECT a.session,
           a.path
    FROM   activity_log AS a
    JOIN   (
              SELECT session, MAX(stamp) AS last_stamp
              FROM   activity_log
              GROUP  BY session
           ) AS l
           ON  a.session = l.session
           AND a.stamp   = l.last_stamp
),
union_pages AS (
    /* union of landing and exit pages – one row per session × page */
    SELECT session, path FROM landing
    UNION
    SELECT session, path FROM exit
)
SELECT
    path,
    COUNT(DISTINCT session) AS session_count   -- unique sessions per page
FROM   union_pages
GROUP  BY path
ORDER  BY session_count DESC;