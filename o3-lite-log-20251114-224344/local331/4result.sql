WITH ordered AS (
    SELECT
        "session",
        "stamp",
        "path",
        LAG("path", 1) OVER (PARTITION BY "session" ORDER BY "stamp") AS prev1_path,
        LAG("path", 2) OVER (PARTITION BY "session" ORDER BY "stamp") AS prev2_path
    FROM "activity_log"
),
third_page_after_two_details AS (
    SELECT
        "path" AS third_page
    FROM ordered
    WHERE prev1_path LIKE '/detail%'    -- immediately previous page is “/detail…”
      AND prev2_path LIKE '/detail%'    -- the page before that is also “/detail…”
)
SELECT
    third_page,
    COUNT(*) AS visit_count
FROM third_page_after_two_details
GROUP BY third_page
ORDER BY visit_count DESC
LIMIT 3;