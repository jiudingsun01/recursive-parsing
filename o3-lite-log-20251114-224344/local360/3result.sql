WITH first_click AS (
    /* 1.  Each session’s first “/detail” click or “/complete” conversion */
    SELECT
        session,
        MIN(stamp) AS first_click_stamp
    FROM activity_log
    WHERE path LIKE '/detail%' OR path LIKE '/complete%'
    GROUP BY session
),
pre_event_counts AS (
    /* 2.  How many search-type events happened *before* that first click/conversion */
    SELECT
        fc.session,
        SUM(
            CASE
                WHEN a.stamp < fc.first_click_stamp
                     AND a.search_type IS NOT NULL
                     AND a.search_type <> ''
                THEN 1 ELSE 0
            END
        ) AS pre_cnt
    FROM first_click fc
    LEFT JOIN activity_log a
           ON a.session = fc.session
    GROUP BY fc.session
),
min_cnt AS (
    /* 3.  Find the minimum such count across all sessions */
    SELECT MIN(pre_cnt) AS min_pre_cnt
    FROM pre_event_counts
),
target_sessions AS (
    /* 4.  Keep only sessions that attain this minimum */
    SELECT pec.session
    FROM pre_event_counts AS pec
    JOIN min_cnt mc
      ON pec.pre_cnt = mc.min_pre_cnt
)
 /* 5.  Return each qualifying session with the path and search_type
        of its first “/detail” or “/complete” event */
SELECT
    al.session,
    al.path,
    al.search_type
FROM activity_log AS al
JOIN first_click fc
  ON al.session = fc.session
 AND al.stamp  = fc.first_click_stamp
JOIN target_sessions ts
  ON al.session = ts.session
ORDER BY al.session;