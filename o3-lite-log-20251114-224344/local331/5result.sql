WITH ordered AS (
    SELECT
        "path",
        LAG("path", 1) OVER (PARTITION BY "session" ORDER BY "stamp") AS prev1,
        LAG("path", 2) OVER (PARTITION BY "session" ORDER BY "stamp") AS prev2
    FROM "activity_log"
),
third_pages AS (
    SELECT
        "path" AS third_page
    FROM ordered
    WHERE prev1 LIKE '/detail%'    -- first consecutive '/detail' visit
      AND prev2 LIKE '/detail%'    -- second consecutive '/detail' visit
)
SELECT
    third_page,
    COUNT(*) AS visit_count
FROM third_pages
GROUP BY third_page
ORDER BY visit_count DESC
LIMIT 3;