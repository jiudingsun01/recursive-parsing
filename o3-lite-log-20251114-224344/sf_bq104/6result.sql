WITH latest_refresh AS (
    /* Most recent refresh date in the rising-terms table */
    SELECT MAX("refresh_date") AS "latest_refresh_date"
    FROM GOOGLE_TRENDS.GOOGLE_TRENDS.TOP_RISING_TERMS
),
latest_week AS (
    /* Latest week corresponding to that refresh date */
    SELECT MAX("week") AS "latest_week"
    FROM GOOGLE_TRENDS.GOOGLE_TRENDS.TOP_RISING_TERMS tr
    JOIN latest_refresh lr
      ON tr."refresh_date" = lr."latest_refresh_date"
),
target_week AS (
    /* Week exactly 52 weeks (one year) before the latest week */
    SELECT DATEADD(week, -52, "latest_week") AS "target_week"
    FROM latest_week
),
candidates AS (
    /* All rows for the target week at the most-recent refresh date */
    SELECT
        tr."term",
        tr."rank"
    FROM GOOGLE_TRENDS.GOOGLE_TRENDS.TOP_RISING_TERMS tr
    JOIN latest_refresh lr
      ON tr."refresh_date" = lr."latest_refresh_date"
    JOIN target_week tw
      ON tr."week" = tw."target_week"
)
SELECT
    "term",
    "rank"
FROM candidates
ORDER BY "rank" ASC, "term" ASC
LIMIT 1;