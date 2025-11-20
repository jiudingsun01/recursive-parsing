-- Identify the user whose activity span (measured in months from their first
-- activity) is the longest among those who:
--   1. Have at least one missing month inside their activity span, and
--   2. Stopped being active before September 2024.
--
-- Return that user’s ID (`by`) and the total month count of their span
-- (month 1 = first active month).

WITH filtered AS (
  -- All events up to (and including) 10 Sep 2024, reduced to month resolution
  SELECT
    `by` AS user_id,
    DATE_TRUNC(DATE(`timestamp`), MONTH) AS activity_month
  FROM `bigquery-public-data.hacker_news.full`
  WHERE
    `timestamp` < TIMESTAMP('2024-09-11')     -- up-through 2024-09-10 23:59:59 UTC
    AND `by` IS NOT NULL                      -- ignore null / anonymous users
),

per_user AS (
  -- Per-user first/last month and how many distinct months they were active
  SELECT
    user_id,
    MIN(activity_month) AS first_month,
    MAX(activity_month) AS last_month,
    COUNT(DISTINCT activity_month) AS active_months
  FROM filtered
  GROUP BY user_id
),

inactive_users AS (
  -- Users who became inactive (no activity after their last month)
  -- and who have at least one “gap month” inside their activity span
  SELECT
    user_id,
    DATE_DIFF(last_month, first_month, MONTH) + 1 AS month_number, -- span length
    active_months
  FROM per_user
  WHERE
    -- at least one missing month inside the span
    (DATE_DIFF(last_month, first_month, MONTH) + 1) > active_months
    -- stopped before 2024-09 (so currently inactive)
    AND last_month < DATE '2024-09-01'
)

-- Pick the user with the longest span (highest month_number)
SELECT
  user_id,
  month_number
FROM inactive_users
ORDER BY month_number DESC
LIMIT 1;