/* Top-ranked rising search term (lowest rank value) for the week exactly
   52 weeks prior to the latest week in the dataset, using the most
   recent refresh date */
WITH latest_refresh AS (
    SELECT MAX("refresh_date") AS "refresh_date"
    FROM GOOGLE_TRENDS.GOOGLE_TRENDS.TOP_RISING_TERMS
),
latest_week AS (
    SELECT MAX("week") AS "latest_week"
    FROM GOOGLE_TRENDS.GOOGLE_TRENDS.TOP_RISING_TERMS tr
    JOIN latest_refresh lr
      ON tr."refresh_date" = lr."refresh_date"
),
target_week AS (
    SELECT DATEADD(week, -52, "latest_week") AS "target_week"
    FROM latest_week
)
SELECT
    tr."term",
    tr."rank",
    tr."week"
FROM
    GOOGLE_TRENDS.GOOGLE_TRENDS.TOP_RISING_TERMS tr
    JOIN latest_refresh lr
      ON tr."refresh_date" = lr."refresh_date"
    JOIN target_week tw
      ON tr."week" = tw."target_week"
ORDER BY
    tr."rank" ASC
LIMIT 1;