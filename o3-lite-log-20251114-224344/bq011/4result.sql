-- distinct pseudo users with positive engagement time in 7-day window (Jan 1-7 2021)
-- but without any positive engagement time in the last 2 days (Jan 6-7 2021)

WITH engaged AS (
  -- all user_engagement events whose engagement_time_msec > 0
  SELECT
    user_pseudo_id,
    event_date
  FROM
    `bigquery-public-data.ga4_obfuscated_sample_ecommerce.events_202101*`,
    UNNEST(event_params) AS ep
  WHERE
    _TABLE_SUFFIX BETWEEN '20210101' AND '20210107'      -- look at tables for Jan-01 … Jan-07
    AND event_name = 'user_engagement'                   -- engagement event
    AND ep.key  = 'engagement_time_msec'                 -- the specific parameter
    AND ep.value.int_value > 0                           -- positive engagement time
    AND user_pseudo_id IS NOT NULL
),

-- users with ≥1 positive engagement in the full 7-day window
seven_day AS (
  SELECT DISTINCT user_pseudo_id
  FROM engaged                                       -- already limited to Jan 1-7
),

-- users with ≥1 positive engagement in the last 2 days (Jan 6-7)
two_day AS (
  SELECT DISTINCT user_pseudo_id
  FROM engaged
  WHERE event_date BETWEEN '20210106' AND '20210107'
)

SELECT COUNT(*) AS distinct_users
FROM (
  SELECT user_pseudo_id
  FROM seven_day
  WHERE user_pseudo_id NOT IN (SELECT user_pseudo_id FROM two_day)
);