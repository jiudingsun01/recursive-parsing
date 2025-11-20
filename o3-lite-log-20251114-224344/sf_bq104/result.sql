WITH latest_refresh AS (
    SELECT MAX("refresh_date") AS max_refresh_date
    FROM GOOGLE_TRENDS.GOOGLE_TRENDS.TOP_RISING_TERMS
),
latest_week AS (
    SELECT MAX("week") AS max_week
    FROM GOOGLE_TRENDS.GOOGLE_TRENDS.TOP_RISING_TERMS
    WHERE "refresh_date" = (SELECT max_refresh_date FROM latest_refresh)
),
target_week AS (
    SELECT DATEADD(week, -52, max_week) AS target_week
    FROM latest_week
)
SELECT
    tr."term",
    tr."rank",
    tr."week"
FROM GOOGLE_TRENDS.GOOGLE_TRENDS.TOP_RISING_TERMS tr
WHERE tr."refresh_date" = (SELECT max_refresh_date FROM latest_refresh)
  AND tr."week" = (SELECT target_week FROM target_week)
ORDER BY tr."rank" ASC
LIMIT 1;