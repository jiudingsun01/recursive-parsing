WITH landing AS (
    /* landing (first) page for every session */
    SELECT  al.session,
            al.path
    FROM    activity_log AS al
    JOIN   (SELECT session,
                   MIN(stamp) AS first_stamp
            FROM   activity_log
            GROUP  BY session) AS f
           ON  al.session = f.session
           AND al.stamp   = f.first_stamp
),
exit AS (
    /* exit (last) page for every session */
    SELECT  al.session,
            al.path
    FROM    activity_log AS al
    JOIN   (SELECT session,
                   MAX(stamp) AS last_stamp
            FROM   activity_log
            GROUP  BY session) AS l
           ON  al.session = l.session
           AND al.stamp   = l.last_stamp
),
first_last AS (
    /* union of landing & exit pages, one row per (session, path) */
    SELECT DISTINCT session, path FROM landing
    UNION
    SELECT DISTINCT session, path FROM exit
)
SELECT  path,
        COUNT(DISTINCT session) AS unique_session_cnt
FROM    first_last
GROUP BY path
ORDER BY unique_session_cnt DESC, path;