WITH per_session AS (
    /* get first and last time-stamp for every session */
    SELECT
        session,
        MIN(stamp) AS first_stamp,
        MAX(stamp) AS last_stamp
    FROM activity_log
    GROUP BY session
),
landing AS (
    /* pages that are landing pages (first page in the session) */
    SELECT
        al.session,
        al.path
    FROM activity_log AS al
    JOIN per_session AS ps
      ON al.session = ps.session
     AND al.stamp   = ps.first_stamp
    WHERE al.path IS NOT NULL
),
exit AS (
    /* pages that are exit pages (last page in the session) */
    SELECT
        al.session,
        al.path
    FROM activity_log AS al
    JOIN per_session AS ps
      ON al.session = ps.session
     AND al.stamp   = ps.last_stamp
    WHERE al.path IS NOT NULL
),
landing_exit_union AS (
    /* union keeps only one row when the same page is both landing and exit
       for the same session */
    SELECT session, path FROM landing
    UNION
    SELECT session, path FROM exit
)
SELECT
    path,
    COUNT(DISTINCT session) AS unique_sessions
FROM landing_exit_union
GROUP BY path
ORDER BY unique_sessions DESC,
         path;