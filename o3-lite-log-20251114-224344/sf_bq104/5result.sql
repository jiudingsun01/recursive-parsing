WITH ALL_RISING AS (   /* combine rising–term tables */
    SELECT "refresh_date",
           "week",
           "rank",
           "term"
    FROM GOOGLE_TRENDS.GOOGLE_TRENDS.TOP_RISING_TERMS
    UNION ALL
    SELECT "refresh_date",
           "week",
           "rank",
           "term"
    FROM GOOGLE_TRENDS.GOOGLE_TRENDS.INTERNATIONAL_TOP_RISING_TERMS
),
LATEST_REFRESH AS (    /* most-recent refresh date */
    SELECT MAX("refresh_date") AS "max_refresh_date"
    FROM ALL_RISING
),
LATEST_WEEK AS (       /* latest week within that refresh date */
    SELECT MAX("week") AS "max_week"
    FROM ALL_RISING AR
    JOIN LATEST_REFRESH LR
      ON AR."refresh_date" = LR."max_refresh_date"
),
TARGET_WEEK AS (       /* week exactly 52 weeks (1 year) prior */
    SELECT DATEADD(week, -52, "max_week") AS "target_week"
    FROM LATEST_WEEK
),
CANDIDATES AS (
    SELECT AR."term",
           AR."rank",
           AR."week"
    FROM ALL_RISING AR
    JOIN LATEST_REFRESH LR
      ON AR."refresh_date" = LR."max_refresh_date"
    JOIN TARGET_WEEK TW
      ON AR."week" = TW."target_week"
)
SELECT "term",
       "rank",
       "week"
FROM CANDIDATES
QUALIFY ROW_NUMBER() OVER (ORDER BY "rank" ASC, "term") = 1;