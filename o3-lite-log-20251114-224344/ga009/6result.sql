-- Average number of engaged sessions per user in December 2020
WITH event_flat AS (
  -- 1.  Pull December-2020 events and extract needed parameters
  SELECT
    user_pseudo_id,
    -- every event carries the ga_session_id parameter
    (SELECT ep.value.int_value
       FROM UNNEST(event_params) AS ep
      WHERE ep.key = 'ga_session_id'
      LIMIT 1)                         AS ga_session_id,
    -- session_engaged can be stored either as string '1' or int_value = 1
    (SELECT
         IFNULL(ep.value.string_value,
                CAST(ep.value.int_value AS STRING))
       FROM UNNEST(event_params) AS ep
      WHERE ep.key = 'session_engaged'
      LIMIT 1)                         AS session_engaged_flag
  FROM `bigquery-public-data.ga4_obfuscated_sample_ecommerce.events_202012*`
  WHERE _TABLE_SUFFIX BETWEEN '20201201' AND '20201231'
),

engaged_sessions AS (
  -- 2.  Keep only engaged sessions (session_engaged = '1')
  SELECT DISTINCT
    user_pseudo_id,
    ga_session_id
  FROM event_flat
  WHERE session_engaged_flag = '1'
        AND ga_session_id IS NOT NULL
),

user_level_counts AS (
  -- 3.  Count engaged sessions per user
  SELECT
    user_pseudo_id,
    COUNT(*) AS engaged_session_cnt
  FROM engaged_sessions
  GROUP BY user_pseudo_id
)

-- 4.  Compute the average engaged sessions per user
SELECT
  AVG(engaged_session_cnt) AS avg_engaged_sessions_per_user
FROM user_level_counts;