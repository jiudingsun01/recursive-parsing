-- Average difference in page-views between purchasers and non-purchasers
WITH dec_events AS (
  -- Keep only December-2020 data and the two event types we need
  SELECT
    user_pseudo_id,
    event_name
  FROM `bigquery-public-data.ga4_obfuscated_sample_ecommerce.events_202012*`
  WHERE _TABLE_SUFFIX BETWEEN '20201201' AND '20201231'
    AND event_name IN ('page_view', 'purchase')
),
user_level AS (
  -- One row per user with page-view count and purchaser flag
  SELECT
    user_pseudo_id,
    COUNTIF(event_name = 'page_view')              AS pageviews,
    COUNTIF(event_name = 'purchase') > 0 AS is_purchaser
  FROM dec_events
  GROUP BY user_pseudo_id
),
avg_by_group AS (
  -- Average page-views for purchasers vs. non-purchasers
  SELECT
    is_purchaser,
    AVG(pageviews) AS avg_pageviews
  FROM user_level
  GROUP BY is_purchaser
)
SELECT
  MAX(CASE WHEN is_purchaser THEN avg_pageviews END)
  -
  MAX(CASE WHEN NOT is_purchaser THEN avg_pageviews END) AS avg_pageviews_difference
FROM avg_by_group;