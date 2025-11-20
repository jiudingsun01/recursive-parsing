WITH filtered AS (
    /* 1.  Keep only events up to 2024-09-10 and extract the month of each activity */
    SELECT
        `by` AS user_id,
        TIMESTAMP_TRUNC(`timestamp`, MONTH) AS activity_month      -- first day of the month at 00:00 UTC
    FROM `bigquery-public-data.hacker_news.full`
    WHERE `by`        IS NOT NULL
      AND `timestamp` <  TIMESTAMP('2024-09-10')                   -- ignore anything on/after 10-Sep-2024
),

per_user AS (
    /* 2.  Per user: first month, last month and how many distinct months they were active */
    SELECT
        user_id,
        MIN(activity_month)                          AS first_month_ts,
        MAX(activity_month)                          AS last_month_ts,
        COUNT(DISTINCT activity_month)               AS active_months
    FROM filtered
    GROUP BY user_id
),

per_user_stats AS (
    /* 3.  Compute span length in months and the “month number” of last activity            */
    SELECT
        user_id,
        first_month_ts,
        last_month_ts,
        active_months,
        /* total months in span  = months between first and last (inclusive)                */
        DATE_DIFF(DATE(last_month_ts), DATE(first_month_ts), MONTH) + 1 AS span_months,
        /* month number (0-based) of last activity since first activity month               */
        DATE_DIFF(DATE(last_month_ts), DATE(first_month_ts), MONTH)     AS month_number
    FROM per_user
    /* 4.  User is considered inactive if nothing after their last_month (before Sep-2024)  */
    WHERE last_month_ts < TIMESTAMP('2024-09-01')    -- no activity in Sep-2024
),

candidates AS (
    /* 5.  Keep only users who had at least one missing month inside their activity span    */
    SELECT *
    FROM per_user_stats
    WHERE active_months < span_months                -- at least one gap month
)

/* 6.  Return the user with the highest month_number (longest observed span)               */
SELECT
    user_id,
    month_number
FROM candidates
ORDER BY month_number DESC, user_id
LIMIT 1;