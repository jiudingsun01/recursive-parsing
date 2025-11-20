WITH first_conv AS (
    /* 1. find the first “/detail” click or “/complete” conversion per session */
    SELECT
        session,
        MIN(stamp) AS first_conv_stamp
    FROM activity_log
    WHERE path LIKE '%/detail%' OR path LIKE '%/complete%'
    GROUP BY session
),
pre_conv_events AS (
    /* 2. events (with non-empty search_type) that happened before that first conversion */
    SELECT
        a.session,
        a.path,
        a.search_type,
        a.stamp
    FROM activity_log AS a
    JOIN first_conv AS f
        ON a.session = f.session
    WHERE a.search_type <> ''                    -- non-empty search_type
      AND a.search_type IS NOT NULL
      AND a.stamp < f.first_conv_stamp           -- before the first conversion
),
event_counts AS (
    /* 3. number of such events per session */
    SELECT
        session,
        COUNT(*) AS pre_event_cnt
    FROM pre_conv_events
    GROUP BY session
),
min_cnt AS (
    /* 4. minimum of those counts */
    SELECT MIN(pre_event_cnt) AS min_cnt FROM event_counts
),
target_sessions AS (
    /* 5. sessions whose count equals that minimum */
    SELECT e.session
    FROM event_counts AS e
    JOIN min_cnt AS m ON e.pre_event_cnt = m.min_cnt
)
/* 6. return the qualifying sessions with paths and search types */
SELECT
    p.session,
    p.path,
    p.search_type
FROM pre_conv_events AS p
JOIN target_sessions AS t
  ON p.session = t.session
ORDER BY
    p.session,
    p.stamp;