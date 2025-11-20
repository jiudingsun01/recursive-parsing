/*  Average number of engaged sessions per user during December-2020
    – scans only the 31 December-2020 daily export tables
    – reads only two necessary columns (user_pseudo_id, event_params)
    – considers a session (user_pseudo_id + ga_session_id) engaged
      when event_name = 'user_engagement' AND session_engaged = 1     */

WITH dec_events AS (
  SELECT
    user_pseudo_id,

    -- pull needed parameters in one pass through event_params
    MAX(IF(ep.key = 'ga_session_id', ep.value.int_value, NULL))      AS ga_session_id,
    MAX(
        IF(
            ep.key = 'session_engaged'
            AND (ep.value.string_value = '1' OR ep.value.int_value = 1),
            1,
            0)
       )                                                             AS session_engaged_flag
  FROM `bigquery-public-data.ga4_obfuscated_sample_ecommerce.events_202012*`,
       UNNEST(event_params) AS ep
  WHERE event_name = 'user_engagement'                -- far fewer rows to scan
    AND _TABLE_SUFFIX BETWEEN '20201201' AND '20201231'
  GROUP BY
    user_pseudo_id,
    event_timestamp                                       -- keeps one row per event
),
engaged_sessions AS (
  -- keep only rows that are part of engaged sessions and have a ga_session_id
  SELECT DISTINCT
    user_pseudo_id,
    ga_session_id
  FROM dec_events
  WHERE session_engaged_flag = 1
    AND ga_session_id IS NOT NULL
),
user_session_counts AS (
  SELECT
    user_pseudo_id,
    COUNT(*) AS engaged_sessions
  FROM engaged_sessions
  GROUP BY user_pseudo_id
)

SELECT
  AVG(engaged_sessions) AS avg_engaged_sessions_per_user
FROM user_session_counts;