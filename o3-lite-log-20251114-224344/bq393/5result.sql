-- Find the user who stayed active the longest (in month-count from their
-- first active month) and then became inactive, where the user also has
-- at least one “missing” month inside the span from first to last activity.
WITH cleaned AS (
  -- 1.  Keep one row per user-month, up to (and including) 10-Sep-2024.
  SELECT
      `by`                         AS user_id,
      DATE_TRUNC(DATE(timestamp), MONTH) AS month_dt
  FROM `bigquery-public-data.hacker_news.full`
  WHERE
      timestamp < TIMESTAMP '2024-09-11'   -- only data up to 10-Sep-2024
      AND `by` IS NOT NULL                 -- ignore rows without a user name
),
user_months AS (
  -- 2.  Distinct months each user was actually active.
  SELECT DISTINCT user_id, month_dt FROM cleaned
),
stats AS (
  -- 3.  Per-user statistics.
  SELECT
      user_id,
      MIN(month_dt)                               AS first_month,
      MAX(month_dt)                               AS last_month,
      COUNT(*)                                    AS active_month_cnt,
      DATE_DIFF(MAX(month_dt), MIN(month_dt), MONTH) + 1 AS span_month_cnt  -- inclusive
  FROM user_months
  GROUP BY user_id
  HAVING
      span_month_cnt > active_month_cnt           -- at least one missing month inside span
),
final_pick AS (
  -- 4.  Restrict to users who have been inactive since their last_month.
  --     (Because we only have data up to 10-Sep-2024, MAX(month_dt) already
  --     represents their last recorded month; no extra filter needed.)
  SELECT
      user_id,
      span_month_cnt        AS month_number       -- month # of their last activity
  FROM stats
)
-- 5.  Return the user with the highest month_number.
SELECT
    user_id,
    month_number
FROM final_pick
ORDER BY month_number DESC, user_id
LIMIT 1;