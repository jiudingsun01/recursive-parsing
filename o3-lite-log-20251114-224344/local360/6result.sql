WITH first_cv AS (            /* first “/detail” click or “/complete” conversion in each session */
    SELECT
        session,
        MIN(stamp) AS first_cv_stamp
    FROM activity_log
    WHERE path LIKE '%/detail%' OR path LIKE '%/complete%'
    GROUP BY session
),
pre_cnt AS (                  /* how many search-type events happened before that first CV */
    SELECT
        al.session,
        COUNT(*) AS pre_event_cnt
    FROM activity_log AS al
    JOIN first_cv  AS fc
      ON al.session = fc.session
     AND al.stamp  < fc.first_cv_stamp          -- before first CV
    WHERE al.search_type IS NOT NULL
      AND al.search_type <> ''                  -- only events that have a search_type
    GROUP BY al.session
),
min_cnt AS (                  /* minimum number of such events among all sessions */
    SELECT MIN(pre_event_cnt) AS m FROM pre_cnt
),
target_sessions AS (          /* sessions whose count equals that minimum */
    SELECT pc.session
    FROM   pre_cnt pc
    JOIN   min_cnt mc ON pc.pre_event_cnt = mc.m
)
SELECT
    al.session,
    al.path,
    al.search_type
FROM activity_log AS al
JOIN target_sessions ts       ON al.session = ts.session
JOIN first_cv        fc       ON al.session = fc.session
WHERE al.stamp < fc.first_cv_stamp            -- events before first CV
  AND al.search_type IS NOT NULL
  AND al.search_type <> ''                    -- only events that were counted
ORDER BY al.session,
         al.stamp;