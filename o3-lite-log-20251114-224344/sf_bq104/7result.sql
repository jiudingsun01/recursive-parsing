WITH latest_refresh AS (                       -- 1. most-recent refresh date
    SELECT MAX("refresh_date") AS latest_refresh_date
    FROM GOOGLE_TRENDS.GOOGLE_TRENDS."TOP_RISING_TERMS"
), latest_week AS (                            -- 2. latest week for that refresh date
    SELECT MAX("week") AS latest_week
    FROM GOOGLE_TRENDS.GOOGLE_TRENDS."TOP_RISING_TERMS" tr
    JOIN latest_refresh lr
      ON tr."refresh_date" = lr.latest_refresh_date
), target_week AS (                            -- 3. week exactly 52 weeks (1 year) earlier
    SELECT DATEADD(week, -52, latest_week) AS target_week
    FROM latest_week
), candidate_rows AS (                         -- 4. rows from that target week & refresh date
    SELECT tr.*
    FROM GOOGLE_TRENDS.GOOGLE_TRENDS."TOP_RISING_TERMS" tr
    JOIN latest_refresh lr
      ON tr."refresh_date" = lr.latest_refresh_date
    JOIN target_week tw
      ON tr."week" = tw.target_week
), ranked AS (                                 -- 5. rank to find top-ranked term
    SELECT
        tr.*,
        ROW_NUMBER() OVER (ORDER BY "rank", "term") AS rn
    FROM candidate_rows tr
)
SELECT
    "term",
    "rank",
    "week",
    "percent_gain",
    "dma_id",
    "dma_name",
    "refresh_date"
FROM ranked
WHERE rn = 1;