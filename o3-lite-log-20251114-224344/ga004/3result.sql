-- Average page-view difference between purchasers and non-purchasers
WITH user_level AS (
  SELECT
    user_pseudo_id,
    SUM(CASE WHEN event_name = 'page_view' THEN 1 ELSE 0 END)            AS pageviews,
    MAX(IF(event_name = 'purchase', 1, 0))                               AS is_purchaser
  FROM `bigquery-public-data.ga4_obfuscated_sample_ecommerce.events_202012*`
  WHERE _TABLE_SUFFIX BETWEEN '20201201' AND '20201231'                  -- only December 2020
  GROUP BY user_pseudo_id
),
averages AS (
  SELECT
    AVG(CASE WHEN is_purchaser = 1 THEN pageviews END) AS avg_pageviews_purchasers,
    AVG(CASE WHEN is_purchaser = 0 THEN pageviews END) AS avg_pageviews_non_purchasers
  FROM user_level
)
SELECT
  avg_pageviews_purchasers,
  avg_pageviews_non_purchasers,
  (avg_pageviews_purchasers - avg_pageviews_non_purchasers) AS avg_pageviews_difference
FROM averages;