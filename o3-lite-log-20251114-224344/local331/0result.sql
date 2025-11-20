WITH ordered AS (
  SELECT
    "session",
    "stamp",
    "path",
    LAG("path", 1) OVER (PARTITION BY "session" ORDER BY "stamp")  AS prev_path1,
    LAG("path", 2) OVER (PARTITION BY "session" ORDER BY "stamp")  AS prev_path2
  FROM "activity_log"
  WHERE "path" IS NOT NULL
),
third_page_after_two_details AS (
  SELECT
    "path" AS third_page
  FROM ordered
  WHERE prev_path1 = '/detail'
    AND prev_path2 = '/detail'
)
SELECT
  third_page,
  COUNT(*) AS visit_count
FROM third_page_after_two_details
GROUP BY third_page
ORDER BY visit_count DESC
LIMIT 3;