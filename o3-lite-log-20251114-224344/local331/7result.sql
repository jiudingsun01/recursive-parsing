WITH ordered_log AS (
    SELECT
        session,
        stamp,
        path,
        LAG(path, 1) OVER (PARTITION BY session ORDER BY stamp)  AS prev_path_1,
        LAG(path, 2) OVER (PARTITION BY session ORDER BY stamp)  AS prev_path_2
    FROM activity_log
),
third_page AS (
    /* pick the page that comes right after two consecutive '/detail' visits */
    SELECT
        path AS third_visit_path
    FROM ordered_log
    WHERE prev_path_1 LIKE '/detail%'  -- 1st consecutive '/detail'
      AND prev_path_2 LIKE '/detail%'  -- 2nd consecutive '/detail'
)
SELECT
    third_visit_path   AS page_path,
    COUNT(*)           AS visit_count
FROM third_page
GROUP BY third_visit_path
ORDER BY visit_count DESC
LIMIT 3;