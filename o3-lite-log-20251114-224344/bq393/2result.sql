/* Identify the user whose activity spans the greatest number of
   months (counting from their first active month) but who also has
   at least one month of inactivity within that span.  Only data up
   to 2024-09-10 (inclusive) is considered. */

WITH source AS (
  -- 1. Restrict records and normalise to month-start DATE
  SELECT
    `by` AS user_id,
    DATE_TRUNC(DATE(`timestamp`), MONTH) AS activity_month      -- first day of month (DATE)
  FROM `bigquery-public-data.hacker_news.full`
  WHERE
        `timestamp` < TIMESTAMP '2024-09-11'    -- up to 2024-09-10 inclusive
    AND `by` IS NOT NULL                        -- ignore deleted / anonymous
),

user_months AS (
  -- 2. Unique (user, month) pairs
  SELECT DISTINCT user_id, activity_month
  FROM source
),

user_spans AS (
  -- 3. Span statistics per user
  SELECT
    user_id,
    MIN(activity_month) AS first_month,
    MAX(activity_month) AS last_month,
    COUNT(*)            AS active_months,                         -- months with at least one record
    DATE_DIFF(MAX(activity_month), MIN(activity_month), MONTH) + 1
                        AS span_months                            -- total months in span
  FROM user_months
  GROUP BY user_id
),

users_with_gaps AS (
  -- 4. Keep users with at least one missing month inside their span
  SELECT
    user_id,
    span_months       AS last_month_number,  -- month number counting from 1
    span_months - active_months AS missing_months
  FROM user_spans
  WHERE (span_months - active_months) > 0
),

winner AS (
  -- 5. The user with the highest month number (longest span) among those with gaps
  SELECT
    user_id,
    last_month_number
  FROM users_with_gaps
  ORDER BY last_month_number DESC, user_id
  LIMIT 1
)

-- 6. Final output
SELECT
  user_id,
  last_month_number AS month_number
FROM winner;