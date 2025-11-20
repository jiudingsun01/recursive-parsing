WITH target_events AS (                 -- events that are '/detail' clicks or '/complete' conversions
    SELECT
        session,
        stamp,
        path,
        search_type
    FROM activity_log
    WHERE path LIKE '/detail%' OR path LIKE '/complete%'
),
first_target AS (                       -- first such event in every session
    SELECT
        session,
        MIN(stamp) AS target_stamp
    FROM target_events
    GROUP BY session
),
target_event AS (                       -- bring back path & search_type of that first event
    SELECT
        t.session,
        t.path,
        t.search_type,
        t.stamp AS target_stamp
    FROM target_events t
    JOIN first_target f
      ON t.session = f.session
     AND t.stamp   = f.target_stamp
),
pre_counts AS (                         -- how many searchable events occurred before it
    SELECT
        te.session,
        COUNT(al.stamp) AS pre_event_count
    FROM target_event te
    LEFT JOIN activity_log al
           ON al.session      = te.session
          AND al.stamp        < te.target_stamp
          AND al.search_type IS NOT NULL
          AND al.search_type <> ''
    GROUP BY te.session
),
min_count AS (                          -- smallest such count across sessions
    SELECT MIN(pre_event_count) AS min_pre_event_count
    FROM pre_counts
)
SELECT
    pc.session,
    te.path,
    te.search_type
FROM pre_counts AS pc
JOIN min_count  AS mc  ON pc.pre_event_count = mc.min_pre_event_count
JOIN target_event te   ON te.session = pc.session
ORDER BY pc.session;