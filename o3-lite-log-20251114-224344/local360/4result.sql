WITH first_target AS (
    /* 1. For every session, find the time of the first “/detail” click or “/complete” conversion */
    SELECT
        session,
        MIN(stamp) AS first_stamp
    FROM activity_log
    WHERE path LIKE '%/detail%' OR path LIKE '%/complete%'
    GROUP BY session
),
pre_events AS (
    /* 2. Events that occurred BEFORE that first click/conversion
          ‑ only those whose search_type is not empty */
    SELECT
        a.session,
        a.stamp,
        a.path,
        a.search_type
    FROM activity_log AS a
    JOIN first_target AS f
          ON a.session = f.session
         AND a.stamp  < f.first_stamp
    WHERE COALESCE(a.search_type,'') <> ''
),
counts AS (
    /* 3. Count such pre-click/pre-conversion events for each session
          (sessions with zero events are kept by LEFT JOIN) */
    SELECT
        f.session,
        COUNT(pe.stamp) AS cnt
    FROM first_target AS f
    LEFT JOIN pre_events AS pe
           ON f.session = pe.session
    GROUP BY f.session
),
min_cnt AS (
    /* 4. Minimum count across all sessions */
    SELECT MIN(cnt) AS min_cnt FROM counts
),
target_sessions AS (
    /* 5. Sessions that reach the minimum count */
    SELECT session
    FROM counts, min_cnt
    WHERE cnt = min_cnt
)
/* 6. Return every qualifying session together with its pre-events
      (path & search_type).  If a session has zero such events,
      path and search_type will be NULL. */
SELECT
    ts.session,
    pe.path,
    pe.search_type
FROM target_sessions AS ts
LEFT JOIN pre_events AS pe
       ON ts.session = pe.session
ORDER BY ts.session,
         pe.stamp;