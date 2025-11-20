WITH first_target AS (
    /* 1. first '/detail' or '/complete' event time per session */
    SELECT
        session,
        MIN(stamp) AS first_target_stamp
    FROM activity_log
    WHERE path LIKE '%/detail%' 
       OR path LIKE '%/complete%'
    GROUP BY session
),
pre_target_events AS (
    /* 2. events that have a non-empty search_type
          and occurred BEFORE the first target event */
    SELECT
        a.session,
        a.path,
        a.search_type,
        a.stamp
    FROM activity_log AS a
    JOIN first_target AS f
      ON a.session = f.session
    WHERE a.search_type IS NOT NULL
      AND a.search_type <> ''
      AND a.stamp < f.first_target_stamp
),
event_counts AS (
    /* 3. count such events per session */
    SELECT
        session,
        COUNT(*) AS evt_cnt
    FROM pre_target_events
    GROUP BY session
),
min_cnt AS (
    /* 4. smallest count across all sessions */
    SELECT MIN(evt_cnt) AS min_evt_cnt
    FROM event_counts
),
min_sessions AS (
    /* 5. sessions whose count equals the minimum */
    SELECT e.session
    FROM event_counts e
    JOIN min_cnt m
      ON e.evt_cnt = m.min_evt_cnt
)
 /* 6. return the events (path & search_type) for those sessions */
SELECT
    p.session,
    p.path,
    p.search_type
FROM pre_target_events AS p
JOIN min_sessions AS s
  ON p.session = s.session
ORDER BY
    p.session,
    p.stamp;