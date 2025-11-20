WITH first_target AS (
    /* 1.  Identify, per session, the first “/detail” click or “/complete” conversion */
    SELECT
        "session",
        MIN("stamp") AS first_target_stamp
    FROM "activity_log"
    WHERE "path" LIKE '%/detail%' OR "path" LIKE '%/complete%'
    GROUP BY "session"
),
pre_events AS (
    /* 2.  Events (having non-empty search_type) that occur BEFORE the first target event */
    SELECT
        a."session",
        a."path",
        a."search_type"
    FROM "activity_log" AS a
    JOIN first_target AS f
          ON a."session" = f."session"
    WHERE a."stamp" < f.first_target_stamp
      AND a."search_type" IS NOT NULL
      AND a."search_type" <> ''
),
event_counts AS (
    /* 3.  Count such pre-events per session */
    SELECT
        "session",
        COUNT(*) AS cnt
    FROM pre_events
    GROUP BY "session"
),
min_cnt AS (
    /* 4.  Find the minimum of those counts */
    SELECT MIN(cnt) AS min_cnt
    FROM event_counts
)
 /* 5.  Return sessions that share the minimum count together with their
        corresponding pre-events (path & search_type)                      */
SELECT
    ec."session",
    pe."path",
    pe."search_type"
FROM event_counts  AS ec
LEFT JOIN pre_events AS pe
       ON ec."session" = pe."session"
CROSS JOIN min_cnt AS mc
WHERE ec.cnt = mc.min_cnt
ORDER BY ec."session", pe."path";