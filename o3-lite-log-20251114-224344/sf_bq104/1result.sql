WITH latest_refresh AS (                       -- Most recent refresh date
    SELECT MAX("refresh_date") AS "latest_refresh_date"
    FROM GOOGLE_TRENDS.GOOGLE_TRENDS."TOP_RISING_TERMS"
),
latest_week AS (                              -- Latest week within that refresh
    SELECT MAX("week") AS "latest_week"
    FROM GOOGLE_TRENDS.GOOGLE_TRENDS."TOP_RISING_TERMS"
    WHERE "refresh_date" = (SELECT "latest_refresh_date" FROM latest_refresh)
),
target_week AS (                              -- Week exactly 52 weeks (1 year) earlier
    SELECT DATEADD(week, -52, "latest_week") AS "target_week"
    FROM latest_week
)
SELECT
    "term",
    "rank",
    "week",
    "dma_name",
    "dma_id",
    "percent_gain",
    "score"
FROM GOOGLE_TRENDS.GOOGLE_TRENDS."TOP_RISING_TERMS"
WHERE "refresh_date" = (SELECT "latest_refresh_date" FROM latest_refresh)
  AND "week"        = (SELECT "target_week"        FROM target_week)
ORDER BY "rank" ASC
LIMIT 1;