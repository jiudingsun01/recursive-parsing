/* Average number of engaged sessions per user in December-2020 */
WITH engaged_sessions AS (    -- one row per (user, engaged session)
  SELECT DISTINCT
    user_pseudo_id,
    CAST((
      SELECT p.value.int_value
      FROM UNNEST(event_params) AS p
      WHERE p.key = 'ga_session_id' AND p.value.int_value IS NOT NULL
      LIMIT 1
    ) AS INT64) AS ga_session_id
  FROM `bigquery-public-data.ga4_obfuscated_sample_ecommerce.events_202012*`
  WHERE _TABLE_SUFFIX BETWEEN '20201201' AND '20201231'      -- only December 2020 shards
    AND event_name = 'user_engagement'                       -- far fewer rows to scan
    AND EXISTS (                                             -- keep only engaged sessions
      SELECT 1
      FROM UNNEST(event_params) AS ep
      WHERE ep.key = 'session_engaged'
        AND (ep.value.string_value = '1' OR ep.value.int_value = 1)
    )
),
engaged_counts AS (          -- count engaged sessions per user
  SELECT
    user_pseudo_id,
    COUNT(DISTINCT ga_session_id) AS engaged_session_count
  FROM engaged_sessions
  WHERE ga_session_id IS NOT NULL
  GROUP BY user_pseudo_id
),
all_users AS (               -- every user who generated any event in December-2020
  SELECT DISTINCT user_pseudo_id
  FROM `bigquery-public-data.ga4_obfuscated_sample_ecommerce.events_202012*`
  WHERE _TABLE_SUFFIX BETWEEN '20201201' AND '20201231'
)
SELECT
  ROUND(AVG(IFNULL(e.engaged_session_count, 0)), 4) AS avg_engaged_sessions_per_user
FROM all_users AS a
LEFT JOIN engaged_counts AS e
ON a.user_pseudo_id = e.user_pseudo_id;