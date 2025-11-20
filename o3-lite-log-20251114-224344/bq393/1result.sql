-- Find the user who stayed active for the largest number of months
-- (counting from their first-activity month) and then became inactive.
-- Requirements satisfied:
--   • considers data only up to 10-Sep-2024
--   • month_number = months since the user’s first-activity month
--   • user must have at least one “gap” month inside their active span
--   • user must have no activity from their last recorded month onward

WITH events AS (
  -- One row per user per calendar month (up to 10-Sep-2024)
  SELECT
    `by`               AS user_id,
    DATE_TRUNC(DATE(`timestamp`), MONTH) AS activity_month
  FROM
    `bigquery-public-data.hacker_news.full`
  WHERE
        `timestamp` <= TIMESTAMP '2024-09-10'
    AND `by` IS NOT NULL
),
user_months AS (
  SELECT DISTINCT user_id, activity_month FROM events
),
user_summary AS (
  -- First/last month and counts per user
  SELECT
    user_id,
    MIN(activity_month)                 AS first_month,
    MAX(activity_month)                 AS last_month,
    COUNT(*)                            AS distinct_active_months
  FROM user_months
  GROUP BY user_id
),
eligible_users AS (
  -- Keep only those who
  --   • have at least one missing month inside their span
  --   • stopped being active before Sep-2024 (shows inactivity afterwards)
  SELECT
    user_id,
    DATE_DIFF(last_month, first_month, MONTH) + 1 AS month_number,  -- 1-based
    distinct_active_months
  FROM user_summary
  WHERE
        distinct_active_months
        < DATE_DIFF(last_month, first_month, MONTH) + 1          -- at least one gap
    AND last_month < DATE '2024-09-01'                           -- no activity after this
)
-- Pick the user with the largest month_number
SELECT
  user_id,
  month_number
FROM eligible_users
ORDER BY month_number DESC, user_id
LIMIT 1;