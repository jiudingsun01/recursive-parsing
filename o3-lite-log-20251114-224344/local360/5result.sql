WITH first_special AS (
    /* 1. first '/detail' click or '/complete' conversion in each session */
    SELECT
        al.session,
        MIN(al.stamp) AS first_stamp
    FROM activity_log al
    WHERE al.path LIKE '%/detail%' OR al.path LIKE '%/complete%'
    GROUP BY al.session
),
first_special_details AS (
    /* 2. bring the path & search_type of that first special event */
    SELECT
        al.session,
        al.path,
        al.search_type,
        al.stamp
    FROM activity_log al
    JOIN first_special fs
        ON fs.session = al.session
       AND fs.first_stamp = al.stamp
),
pre_events AS (
    /* 3. count events having a non-empty search_type BEFORE the first special event */
    SELECT
        fs.session,
        SUM(
            CASE
                WHEN al.search_type IS NOT NULL
                     AND al.search_type <> '' THEN 1
                ELSE 0
            END
        ) AS pre_cnt
    FROM first_special fs
    LEFT JOIN activity_log al
        ON al.session = fs.session
       AND al.stamp < fs.first_stamp
    GROUP BY fs.session
),
min_cnt AS (
    /* 4. find the minimum count across sessions */
    SELECT MIN(pre_cnt) AS min_cnt FROM pre_events
)
/* 5. return sessions that share the minimum count */
SELECT
    pe.session,
    fsd.path,
    fsd.search_type
FROM pre_events        pe
JOIN min_cnt           mc  ON pe.pre_cnt = mc.min_cnt
JOIN first_special_details fsd ON fsd.session = pe.session;