WITH source AS (
  -- Keep only records up to 10-Sep-2024 and assign each to its calendar month
  SELECT
    `by`                                   AS user_id,
    DATE_TRUNC(DATE(`timestamp`), MONTH)   AS activity_month
  FROM `bigquery-public-data.hacker_news.full`
  WHERE `timestamp` < '2024-09-10'
    AND `by` IS NOT NULL
),
user_months AS (
  -- First/last month and how many distinct months each user posted
  SELECT
    user_id,
    MIN(activity_month)                       AS first_month,
    MAX(activity_month)                       AS last_month,
    COUNT(DISTINCT activity_month)            AS active_months
  FROM source
  GROUP BY user_id
),
user_with_gap AS (
  -- Keep users who (a) have a gap inside their activity span
  -- and (b) stopped posting before Sep-2024 (i.e., became inactive)
  SELECT
    user_id,
    DATE_DIFF(last_month, first_month, MONTH) + 1 AS span_months
  FROM user_months
  WHERE
        -- at least one missing month inside their span
        DATE_DIFF(last_month, first_month, MONTH) + 1 > active_months
    AND last_month < DATE '2024-09-01'            -- inactive afterwards
),
ranked AS (
  -- Rank to get the user whose inactivity starts after the largest span
  SELECT
    user_id,
    span_months AS month_number,
    ROW_NUMBER() OVER (ORDER BY span_months DESC, user_id) AS rn
  FROM user_with_gap
)
SELECT
  user_id,
  month_number
FROM ranked
WHERE rn = 1;