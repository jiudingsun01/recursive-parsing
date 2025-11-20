WITH latest_week AS (                -- most recent week in the dataset
    SELECT MAX("week") AS max_week
    FROM GOOGLE_TRENDS.GOOGLE_TRENDS.TOP_RISING_TERMS
),
target_week AS (                     -- week exactly 52 weeks (1 year) before the latest week
    SELECT DATEADD(week, -52, max_week) AS target_week
    FROM latest_week
),
rows_for_target_week AS (            -- all rows for that target week
    SELECT *
    FROM GOOGLE_TRENDS.GOOGLE_TRENDS.TOP_RISING_TERMS tr
    JOIN target_week tw
      ON tr."week" = tw.target_week
),
latest_refresh_for_target AS (       -- most recent refresh date for that target week
    SELECT MAX("refresh_date") AS max_refresh_date
    FROM rows_for_target_week
),
filtered AS (                        -- rows from the most recent refresh date
    SELECT *
    FROM rows_for_target_week
    WHERE "refresh_date" = (SELECT max_refresh_date FROM latest_refresh_for_target)
)
SELECT
    "term",
    "week",
    "rank",
    "percent_gain",
    "dma_id",
    "dma_name",
    "refresh_date"
FROM filtered
QUALIFY "rank" = MIN("rank") OVER () -- select the top-ranked term
ORDER BY "rank", "term"
LIMIT 1;