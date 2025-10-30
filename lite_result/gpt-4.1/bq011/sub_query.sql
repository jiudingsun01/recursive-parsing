SELECT
  user_pseudo_id,
  event_date,
  SUM(engagement_time_msec) AS total_positive_engagement_time_msec
FROM (
  SELECT
    user_pseudo_id,
    event_date,
    CAST(param.value.int_value AS INT64) AS engagement_time_msec
  FROM `bigquery-public-data.ga4_obfuscated_sample_ecommerce.events_20210101`,
    UNNEST(event_params) AS param
  WHERE param.key = 'engagement_time_msec' AND param.value.int_value IS NOT NULL AND param.value.int_value > 0

  UNION ALL

  SELECT
    user_pseudo_id,
    event_date,
    CAST(param.value.int_value AS INT64) AS engagement_time_msec
  FROM `bigquery-public-data.ga4_obfuscated_sample_ecommerce.events_20210102`,
    UNNEST(event_params) AS param
  WHERE param.key = 'engagement_time_msec' AND param.value.int_value IS NOT NULL AND param.value.int_value > 0

  UNION ALL

  SELECT
    user_pseudo_id,
    event_date,
    CAST(param.value.int_value AS INT64) AS engagement_time_msec
  FROM `bigquery-public-data.ga4_obfuscated_sample_ecommerce.events_20210103`,
    UNNEST(event_params) AS param
  WHERE param.key = 'engagement_time_msec' AND param.value.int_value IS NOT NULL AND param.value.int_value > 0

  UNION ALL

  SELECT
    user_pseudo_id,
    event_date,
    CAST(param.value.int_value AS INT64) AS engagement_time_msec
  FROM `bigquery-public-data.ga4_obfuscated_sample_ecommerce.events_20210104`,
    UNNEST(event_params) AS param
  WHERE param.key = 'engagement_time_msec' AND param.value.int_value IS NOT NULL AND param.value.int_value > 0

  UNION ALL

  SELECT
    user_pseudo_id,
    event_date,
    CAST(param.value.int_value AS INT64) AS engagement_time_msec
  FROM `bigquery-public-data.ga4_obfuscated_sample_ecommerce.events_20210105`,
    UNNEST(event_params) AS param
  WHERE param.key = 'engagement_time_msec' AND param.value.int_value IS NOT NULL AND param.value.int_value > 0

  UNION ALL

  SELECT
    user_pseudo_id,
    event_date,
    CAST(param.value.int_value AS INT64) AS engagement_time_msec
  FROM `bigquery-public-data.ga4_obfuscated_sample_ecommerce.events_20210106`,
    UNNEST(event_params) AS param
  WHERE param.key = 'engagement_time_msec' AND param.value.int_value IS NOT NULL AND param.value.int_value > 0

  UNION ALL

  SELECT
    user_pseudo_id,
    event_date,
    CAST(param.value.int_value AS INT64) AS engagement_time_msec
  FROM `bigquery-public-data.ga4_obfuscated_sample_ecommerce.events_20210107`,
    UNNEST(event_params) AS param
  WHERE param.key = 'engagement_time_msec' AND param.value.int_value IS NOT NULL AND param.value.int_value > 0
)
GROUP BY user_pseudo_id, event_date
ORDER BY event_date, user_pseudo_id