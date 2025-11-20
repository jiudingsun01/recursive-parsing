WITH
-- 1.  First and last time-stamps per session
min_max AS (
    SELECT
        session,
        MIN(stamp) AS first_stamp,
        MAX(stamp) AS last_stamp
    FROM activity_log
    GROUP BY session
),
-- 2.  Landing pages (first page of each session)
landing AS (
    SELECT
        a.session,
        a.path
    FROM activity_log AS a
    JOIN min_max AS m
      ON a.session = m.session
     AND a.stamp   = m.first_stamp
),
-- 3.  Exit pages (last page of each session)
exit AS (
    SELECT
        a.session,
        a.path
    FROM activity_log AS a
    JOIN min_max AS m
      ON a.session = m.session
     AND a.stamp   = m.last_stamp
),
-- 4.  Union of landing and exit pages
session_pages AS (
    SELECT session, path FROM landing
    UNION            -- DISTINCT keeps only one row if a page is both landing and exit in the same session
    SELECT session, path FROM exit
)
-- 5.  Count unique sessions per page
SELECT
    path,
    COUNT(DISTINCT session) AS session_count
FROM session_pages
GROUP BY path
ORDER BY session_count DESC, path;