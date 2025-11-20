-- Identify the user who stayed active the longest (in month-count terms) 
-- and then became inactive, having at least one missing month in the span
-- (only data up to 2024-09-10 is considered).

WITH filtered AS (
  -- Keep only records dated before 10-Sep-2024 and with a valid author
  SELECT
    `by`                          AS user_id,
    DATE_TRUNC(DATE(`timestamp`), MONTH) AS activity_month
  FROM
    `bigquery-public-data.hacker_news.full`
  WHERE
    `timestamp` < TIMESTAMP '2024-09-10'
    AND `by` IS NOT NULL
),

per_user AS (
  -- Derive first/last active months and number of distinct active months
  SELECT
    user_id,
    MIN(activity_month)                        AS first_month,
    MAX(activity_month)                        AS last_month,
    COUNT(DISTINCT activity_month)             AS distinct_active_months
  FROM filtered
  GROUP BY user_id
),

spans AS (
  -- Calculate the span length in months (inclusive) and mark eligibility
  SELECT
    user_id,
    first_month,
    last_month,
    distinct_active_months,
    -- Inclusive month number of the last activity
    DATE_DIFF(last_month, first_month, MONTH) + 1 AS last_month_number,
    -- Analysis end month (first day of Sept-2024)
    DATE '2024-09-01'                           AS analysis_end_month
  FROM per_user
),

eligible AS (
  -- A user is eligible if:
  -- 1. There was at least one “missing” month inside their activity span.
  -- 2. Their last activity month is before Sept-2024 (i.e., now inactive).
  SELECT *
  FROM spans
  WHERE
    distinct_active_months < last_month_number   -- gap inside span
    AND last_month < analysis_end_month          -- inactive afterwards
)

-- Pick the user with the highest month number of last activity
SELECT
  user_id,
  last_month_number AS month_number
FROM eligible
ORDER BY last_month_number DESC
LIMIT 1;