WITH "MAX_REFRESH" AS (
    SELECT MAX("refresh_date") AS "max_refresh_date"
    FROM GOOGLE_TRENDS.GOOGLE_TRENDS.TOP_RISING_TERMS
),
"FILTERED" AS (
    SELECT *
    FROM GOOGLE_TRENDS.GOOGLE_TRENDS.TOP_RISING_TERMS
    WHERE "refresh_date" = (SELECT "max_refresh_date" FROM "MAX_REFRESH")
),
"LATEST_WEEK" AS (
    SELECT MAX("week") AS "latest_week"
    FROM "FILTERED"
),
"TARGET_WEEK" AS (
    SELECT DATEADD(week, -52, "latest_week") AS "target_week"
    FROM "LATEST_WEEK"
),
"TARGET_ROWS" AS (
    SELECT *
    FROM "FILTERED"
    WHERE "week" = (SELECT "target_week" FROM "TARGET_WEEK")
),
"FINAL_RANK" AS (
    SELECT
        *,
        ROW_NUMBER() OVER (ORDER BY "rank" ASC, "percent_gain" DESC) AS "rn"
    FROM "TARGET_ROWS"
)
SELECT
    "term",
    "rank",
    "week",
    "dma_id",
    "dma_name"
FROM "FINAL_RANK"
WHERE "rn" = 1;