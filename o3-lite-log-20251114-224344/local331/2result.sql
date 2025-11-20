WITH ordered AS (
    SELECT
        "session",
        "stamp",
        "path",
        LAG("path", 1)  OVER (PARTITION BY "session" ORDER BY "stamp") AS prev_path,
        LEAD("path", 1) OVER (PARTITION BY "session" ORDER BY "stamp") AS next_path
    FROM "activity_log"
),
seq_after_two_details AS (
    -- pick the 2nd of two consecutive '/detail' views
    SELECT
        next_path AS third_page
    FROM ordered
    WHERE prev_path  LIKE '/detail%'   -- first '/detail'
      AND "path"     LIKE '/detail%'   -- second consecutive '/detail'
      AND next_path IS NOT NULL        -- there is a following (third) page
)
SELECT
    third_page,
    COUNT(*) AS occurrences
FROM seq_after_two_details
GROUP BY third_page
ORDER BY occurrences DESC
LIMIT 3;