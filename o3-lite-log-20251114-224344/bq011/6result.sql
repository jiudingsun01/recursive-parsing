/*  Distinct pseudo-users who had positive engagement_time_msec
    during 2021-01-01–2021-01-07 (inclusive) but none during
    2021-01-06–2021-01-07.                                       */

WITH base AS (
  SELECT
    user_pseudo_id,
    _TABLE_SUFFIX AS event_date,
    -- pick the (first) engagement_time_msec value for the event
    (
      SELECT ep.value.int_value
      FROM UNNEST(event_params) AS ep
      WHERE ep.key = 'engagement_time_msec'
      LIMIT 1
    ) AS engagement_ms
  FROM `bigquery-public-data.ga4_obfuscated_sample_ecommerce.events_2021010*`
  WHERE _TABLE_SUFFIX BETWEEN '20210101' AND '20210107'  -- restrict to 7 required days
    AND event_name = 'user_engagement'                  -- only the relevant event type
    AND user_pseudo_id IS NOT NULL
),

per_user AS (
  SELECT
    user_pseudo_id,
    MAX(CASE WHEN engagement_ms > 0 THEN 1 ELSE 0 END)                            AS has_eng_7d,
    MAX(CASE WHEN event_date IN ('20210106','20210107')
             AND engagement_ms > 0 THEN 1 ELSE 0 END)                             AS has_eng_last2d
  FROM base
  GROUP BY user_pseudo_id
)

SELECT COUNT(*) AS distinct_users
FROM   per_user
WHERE  has_eng_7d = 1      -- positive engagement in 7-day window
  AND  has_eng_last2d = 0; -- none in the last 2 days