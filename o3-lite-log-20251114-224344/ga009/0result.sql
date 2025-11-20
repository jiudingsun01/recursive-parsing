-- Average number of engaged sessions (those with session_engaged = '1')
-- per user during December 2020. 
WITH sessions AS (
  -- 1.  Pull December-2020 events and identify each (user_pseudo_id, ga_session_id) session.
  SELECT
    e.user_pseudo_id,
    -- grab ga_session_id from the event parameters
    ( SELECT CAST(p.value.int_value AS INT64)
      FROM UNNEST(e.event_params) AS p
      WHERE p.key = 'ga_session_id'
    ) AS ga_session_id,
    -- flag if this event has session_engaged = 1
    MAX(
      CASE 
        WHEN ep.key = 'session_engaged' 
             AND (ep.value.string_value = '1' OR ep.value.int_value = 1) 
        THEN 1 ELSE 0 
      END
    ) AS is_session_engaged
  FROM `bigquery-public-data.ga4_obfuscated_sample_ecommerce.events_202012*` AS e
  CROSS JOIN UNNEST(e.event_params) AS ep
  WHERE _TABLE_SUFFIX BETWEEN '20201201' AND '20201231'
  GROUP BY
    e.user_pseudo_id,
    ga_session_id
),
user_session_totals AS (
  -- 2.  Count engaged sessions per user.
  SELECT
    user_pseudo_id,
    COUNTIF(is_session_engaged = 1) AS engaged_sessions
  FROM sessions
  WHERE ga_session_id IS NOT NULL                 -- keep only valid sessions
  GROUP BY user_pseudo_id
)
-- 3.  Compute average engaged sessions per user.
SELECT
  ROUND(AVG(engaged_sessions), 4) AS avg_engaged_sessions_per_user
FROM user_session_totals;