WITH activity AS (
  -- 1. All user actions up to (and including) 10-Sep-2024, reduced to month-level DATE
  SELECT
    `by` AS user_id,
    DATE_TRUNC(CAST(timestamp AS DATE), MONTH) AS activity_month
  FROM `bigquery-public-data.hacker_news.full`
  WHERE `by` IS NOT NULL
    AND timestamp < TIMESTAMP('2024-09-11')          -- up to 10-Sep-2024
),
user_summary AS (
  -- 2. First/last month and #distinct months of activity per user
  SELECT
    user_id,
    MIN(activity_month)                      AS first_month,
    MAX(activity_month)                      AS last_month,
    COUNT(DISTINCT activity_month)           AS distinct_active_months
  FROM activity
  GROUP BY user_id
),
qualified AS (
  -- 3. Keep users who have at least one gap month inside their span
  SELECT
    user_id,
    DATE_DIFF(last_month, first_month, MONTH) + 1 AS total_span_months,
    distinct_active_months,
    last_month
  FROM user_summary
),
gapped AS (
  -- 4. Users who became inactive (no activity after their last month)
  SELECT
    user_id,
    total_span_months AS month_number
  FROM qualified
  WHERE total_span_months > distinct_active_months          -- there was a gap
    AND last_month < DATE_TRUNC(DATE '2024-09-10', MONTH)   -- no activity in/after Sep-2024
),
ranked AS (
  -- 5. Rank to get the user with the largest month_number
  SELECT
    user_id,
    month_number,
    ROW_NUMBER() OVER (ORDER BY month_number DESC, user_id) AS rn
  FROM gapped
)
SELECT
  user_id,
  month_number
FROM ranked
WHERE rn = 1;